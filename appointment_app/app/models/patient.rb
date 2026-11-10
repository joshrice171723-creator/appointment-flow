class Patient < PmsRecord
  self.table_name = "pms.patients"
  belongs_to :guarantor, class_name: "Patient", optional: true
  has_many :appointments
  has_many :contact_permissions

  def contact_permission_for(clinic_id)
    contact_permissions.find { |permission| permission.clinic_id == clinic_id }
  end

  def display_name
    name = "#{first_name} #{last_name}"
    return "Demo Patient ##{id}" if name == "Demo Patient" ||
      (first_name == "Demo Patient" && last_name == "Patient ##{id}")

    name
  end
end
