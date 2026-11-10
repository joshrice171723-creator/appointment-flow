class BoardQuery
  def self.call(clinic_id)
    resolutions = FollowUpResolutionsQuery.call(clinic_id)
    FollowUpCase.for_clinic(clinic_id).includes(:patient, :owner, :events, issues: { visit: :clinic_setting }).map do |entry|
      BoardCaseSerializer.new(entry, resolution: resolutions[entry.id]).as_json
    end.sort_by do |entry|
      [entry["state"] == "attention" && entry["reply_review"] ? 0 : 1, entry["due_at"], entry["id"]]
    end
  end
end
