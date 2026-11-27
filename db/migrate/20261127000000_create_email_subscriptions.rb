class CreateEmailSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :email_subscriptions do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :category, null: false
      t.datetime :unsubscribed_at
      t.datetime :last_sent_at

      t.timestamps
    end

    add_index :email_subscriptions, [ :user_id, :category ], unique: true
  end
end
