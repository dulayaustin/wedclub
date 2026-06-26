class AddOwnerToAccountUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :account_users, :owner, :boolean, null: false, default: false
    add_index :account_users, :account_id, unique: true,
              where: "owner", name: "index_account_users_on_one_owner_per_account"
  end
end
