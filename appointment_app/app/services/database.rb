require "pg"

module Database
  APP_URL = "postgresql://flow_app@127.0.0.1:55439/apex_flow_contact_demo"
  CONNECTION_LOCK = Mutex.new
  # Separate advisory-lock namespaces prevent unrelated workflows sharing a lock.
  SNAPSHOT_LOCK_KEY = 824020
  CLINIC_LOCK_NAMESPACE = 824021
  APPOINTMENT_LOCK_NAMESPACE = 824022
  # PostgreSQL's two-key lock takes signed int32 keys. Collisions only serialize extra work.
  LOCK_KEY_MODULUS = 2_147_483_647
  REQUEST_HASH_SEED = 0

  def self.open
    url = ENV.fetch("DENTAL_DATABASE_URL", APP_URL)
    CONNECTION_LOCK.synchronize do
      if @connected_url != url
        ApplicationRecord.establish_connection(url)
        @connected_url = url
      end
    end
    ApplicationRecord.connection_pool.with_connection do |connection|
      ApplicationRecord.uncached { yield Session.new(connection) }
    end
  end

  # Setup connects with its own credential; application models never use it.
  def self.provision(url)
    PG.connect(url) do |connection|
      connection.type_map_for_results = PG::BasicTypeMapForResults.new(connection)
      yield connection
    end
  end

  # Imports/reset take the exclusive snapshot lock; clinic work shares it, then locks its clinic.
  # Call inside the same transaction as the clinic's writes.
  def self.lock_clinic(clinic_id)
    connection = ApplicationRecord.connection
    key = Integer(clinic_id) % LOCK_KEY_MODULUS
    connection.execute("SELECT pg_advisory_xact_lock_shared(#{SNAPSHOT_LOCK_KEY})")
    connection.execute("SELECT pg_advisory_xact_lock(#{CLINIC_LOCK_NAMESPACE},#{key})")
  end

  def self.lock_snapshot
    ApplicationRecord.connection.execute("SELECT pg_advisory_xact_lock(#{SNAPSHOT_LOCK_KEY})")
  end

  def self.lock_appointment(appointment_id)
    key = Integer(appointment_id) % LOCK_KEY_MODULUS
    ApplicationRecord.connection.execute("SELECT pg_advisory_xact_lock(#{APPOINTMENT_LOCK_NAMESPACE},#{key})")
  end

  def self.lock_request(request_key)
    connection = ApplicationRecord.connection
    key = connection.quote(request_key)
    connection.execute("SELECT pg_advisory_xact_lock(hashtextextended(#{key},#{REQUEST_HASH_SEED}))")
  end

  # Bulk SQL and models must share a connection so locks and rollback cover both.
  class Session
    def initialize(connection)
      @connection = connection
      @raw = connection.raw_connection
      @raw.type_map_for_results = PG::BasicTypeMapForResults.new(@raw)
    end

    delegate :exec, :exec_params, :quote_ident, :escape_literal, to: :@raw

    def transaction
      @connection.transaction do
        @connection.materialize_transactions
        yield self
      end
    end
  end
end
