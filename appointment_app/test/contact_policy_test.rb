require_relative "test_helper"

class ContactPolicyTest < Minitest::Test
  def test_minor_routes_only_to_the_authorized_adult
    guardian = Patient.new(id: 190, birthdate: Date.new(1980, 1, 1),
      wireless_phone: "(512) 555-0190", email: "guardian@example.test", preferred_language: "es")
    child = Patient.new(id: 161, birthdate: Date.new(2015, 1, 1), guarantor_id: guardian.id,
      wireless_phone: "(512) 555-0161", email: "child@example.test", preferred_language: "en")
    permission = ContactPermission.new(authorized_guarantor: guardian)
    policy = ContactPolicy.new(TEST_NOW)

    contact = policy.recipient(patient: child, permission: permission, timezone: "America/Chicago")
    assert_equal guardian.id, contact.id
    assert_equal "+15125550190", contact.phone
    assert_equal "guardian@example.test", contact.email
    assert_equal "es", contact.language

    permission.authorized_guarantor = nil
    assert_nil policy.recipient(patient: child, permission: permission, timezone: "America/Chicago")
    permission.authorized_guarantor = guardian
    child.guarantor_id = guardian.id + 1
    assert_nil policy.recipient(patient: child, permission: permission, timezone: "America/Chicago")
  end

  def test_staff_entered_phone_formats
    policy = ContactPolicy.new(TEST_NOW)
    ["5125550102", "(512) 555-0102", "512.555.0102", "1-512-555-0102",
     " +1 (512) 555\u20110102 ", "512\u00a0555\u20130102"].each do |value|
      assert_equal "+15125550102", policy.phone(value), value.inspect
    end
    [nil, "", "555-0102", "Old number: 512-555-0102", "512-555-0102 x204",
     "512-555-0102 or 512-555-0103", "LQ nine five - 32", "+44 20 7946 0958",
     "(512 555-0102", "512/555/0102", "512\n555-0102"].each do |value|
      assert_nil policy.phone(value), value.inspect
    end
  end

  def test_staff_entered_email_formats
    policy = ContactPolicy.new(TEST_NOW)
    assert_equal "Pat.Smith+Visits@example.test", policy.address(" \tPat.Smith+Visits@EXAMPLE.TEST\u00a0")
    [nil, "", "Pat Smith <pat@example.test>", "pat@example.test; other@example.test",
     "pat..smith@example.test", ".pat@example.test", "pat@-example.test", "pat@example", "pat@example.test\n"].each do |value|
      assert_nil policy.address(value), value.inspect
    end
  end

end
