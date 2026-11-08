class FollowUpCase < ApplicationRecord
  self.table_name = "desk.cases"
  belongs_to :patient, optional: true
  belongs_to :owner, class_name: "StaffMember", optional: true
  has_many :issues, class_name: "FollowUpIssue", foreign_key: :case_id
  has_many :events, class_name: "ActivityEvent", foreign_key: :case_id
  scope :for_clinic, ->(id) { where(clinic_id: id) }
end
