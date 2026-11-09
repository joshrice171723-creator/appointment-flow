Database.open do |db|
  db.transaction do
    Database.lock_snapshot
    unless DemoState.exists?(1)
      ReminderFlow.new(db).import_snapshot
      DemoSeed.load(db, now: ENV["SEED_AT"] ? Time.iso8601(ENV.fetch("SEED_AT")) : Time.current)
    end
  end
end
