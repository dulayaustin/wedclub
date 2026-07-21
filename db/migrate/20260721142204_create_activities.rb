class CreateActivities < ActiveRecord::Migration[8.1]
  # An Activity is one thing that happened, recorded once. Notifications fan it
  # out to the users who should hear about it — see CreateNotifications.
  def change
    create_table :activities do |t|
      t.references :account, null: false, foreign_key: true
      # Null for system-generated activities: the payment scan has no actor.
      t.references :actor,   null: true,  foreign_key: { to_table: :users }
      t.references :subject, polymorphic: true, null: false

      t.integer  :kind,  null: false
      # Rendered at creation time, not derived on display — an activity is a
      # snapshot of a moment, so renaming a supplier must not rewrite history.
      t.string   :title, null: false
      t.string   :body
      t.string   :url
      t.date     :reference_date
      # Per-kind structured extras (changed attributes, old/new values) that
      # would otherwise need a column each.
      t.jsonb    :data, null: false, default: {}

      t.timestamps
    end

    add_index :activities, [ :account_id, :created_at ]

    # Payment milestones are one-shot per subject, which is what makes the daily
    # scan idempotent. Activity-style kinds are repeatable and deliberately
    # excluded. Keep this predicate in sync with
    # Activity::PAYMENT_MILESTONE_KINDS.
    add_index :activities,
              [ :account_id, :subject_type, :subject_id, :kind ],
              unique: true,
              where: "kind IN (0, 1, 2)",
              name: "index_activities_on_account_and_payment_milestone"
  end
end
