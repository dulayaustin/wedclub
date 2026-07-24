class CreateNotifications < ActiveRecord::Migration[8.1]
  # Delivery of an Activity to one user, plus that user's read state. All
  # content lives on the activity; this table stays deliberately thin.
  def change
    create_table :notifications do |t|
      t.references :user,     null: false, foreign_key: true
      t.references :activity, null: false, foreign_key: true
      # Denormalized from the activity so the bell can scope by account without
      # a join on every page load.
      t.references :account,  null: false, foreign_key: true

      t.datetime :read_at

      t.timestamps
    end

    add_index :notifications, [ :user_id, :account_id, :read_at ]
    add_index :notifications, [ :user_id, :activity_id ], unique: true
  end
end
