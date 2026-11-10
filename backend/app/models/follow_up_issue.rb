class FollowUpIssue < ApplicationRecord
  self.table_name = "desk.issues"
  belongs_to :follow_up_case, foreign_key: :case_id
  belongs_to :resolution_event, class_name: "ActivityEvent", optional: true
  belongs_to :visit
  scope :open, -> { where(resolved_at: nil) }
  scope :for_clinic, ->(id) { where(case_id: FollowUpCase.for_clinic(id).select(:id)) }
end
