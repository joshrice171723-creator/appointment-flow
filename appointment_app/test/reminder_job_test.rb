require_relative "test_helper"
require "stringio"

class ReminderJobTest < Minitest::Test
  def setup
    restore_demo_fixture
  end

  def test_repeated_job_does_not_repeat_daily_deliveries
    ClinicSetting.update_all(last_reminder_on: nil)
    ReminderJob.new.perform
    counts = [Message.count, MessageItem.count]
    dates = ClinicSetting.order(:clinic_id).pluck(:last_reminder_on)
    ReminderJob.new.perform
    assert_equal counts, [Message.count, MessageItem.count]
    assert_equal dates, ClinicSetting.order(:clinic_id).pluck(:last_reminder_on)
    assert_includes dates, TEST_NOW.to_date
  end

  def test_source_failure_reaches_sidekiq_without_sending_or_exposing_payload
    original_read = PmsReplica.method(:read)
    original_logger = Rails.logger
    output = StringIO.new
    Rails.logger = Logger.new(output)
    PmsReplica.define_singleton_method(:read) { raise ReminderFlow::Conflict, "private patient payload" }
    ClinicSetting.update_all(last_reminder_on: nil)
    before = [Message.count, SourceSync.first.last_synced_at]
    failure = assert_raises(ReminderJob::Failure) { ReminderJob.new.perform }
    assert_equal before, [Message.count, SourceSync.first.last_synced_at]
    assert ClinicSetting.where.not(last_reminder_on: nil).empty?
    assert_nil failure.cause
    refute_includes failure.message, "private patient payload"
    refute_includes output.string, "private patient payload"
    assert_includes output.string, "PMS refresh"
  ensure
    PmsReplica.define_singleton_method(:read, original_read)
    Rails.logger = original_logger
  end

  def test_failed_batch_can_be_retried_without_duplicate_delivery
    original_batch = ReminderFlow.instance_method(:run_daily_batch)
    ClinicSetting.update_all(last_reminder_on: nil)
    ReminderFlow.define_method(:run_daily_batch) do |clinic_id, day|
      original_batch.bind_call(self, clinic_id, day)
      raise "failure after batch writes"
    end
    before = Message.count
    assert_raises(ReminderJob::Failure) { ReminderJob.new.perform }
    assert_equal before, Message.count
    assert ClinicSetting.where.not(last_reminder_on: nil).empty?
    ReminderFlow.define_method(:run_daily_batch, original_batch)
    ReminderJob.new.perform
    after = Message.count
    ReminderJob.new.perform
    assert_equal after, Message.count
    assert_includes ClinicSetting.pluck(:last_reminder_on), TEST_NOW.to_date
  ensure
    ReminderFlow.define_method(:run_daily_batch, original_batch)
  end
end
