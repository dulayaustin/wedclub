class CreateAccountCollaboratorInvites < ActiveRecord::Migration[8.1]
  def change
    create_table :account_collaborator_invites do |t|
      t.references :account, null: false, foreign_key: true
      t.references :inviter, null: false, foreign_key: { to_table: :users }
      t.references :accepted_by, foreign_key: { to_table: :users }
      t.string   :email, null: false
      t.integer  :role, null: false, default: 0
      t.string   :token, null: false
      t.datetime :accepted_at
      t.datetime :expires_at, null: false

      t.timestamps
    end

    add_index :account_collaborator_invites, :token, unique: true
    add_index :account_collaborator_invites, [ :account_id, :email ], unique: true,
              where: "accepted_at IS NULL",
              name: "index_collaborator_invites_on_pending_email_per_account"
  end
end
