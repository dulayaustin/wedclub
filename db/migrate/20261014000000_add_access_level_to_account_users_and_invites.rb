class AddAccessLevelToAccountUsersAndInvites < ActiveRecord::Migration[8.1]
  def up
    add_column :account_users, :access_level, :integer, default: 0, null: false
    add_column :account_collaborator_invites, :access_level, :integer, default: 0, null: false

    execute <<~SQL
      UPDATE account_users AS member
      SET access_level = 1
      FROM account_users AS owner_membership
      WHERE owner_membership.account_id = member.account_id
        AND owner_membership.owner
        AND owner_membership.role IN (1, 2)
        AND member.role = 0
        AND NOT member.owner
    SQL

    execute <<~SQL
      UPDATE account_collaborator_invites AS invite
      SET access_level = 1
      FROM account_users AS owner_membership
      WHERE owner_membership.account_id = invite.account_id
        AND owner_membership.owner
        AND owner_membership.role IN (1, 2)
        AND invite.role = 0
        AND invite.accepted_at IS NULL
    SQL
  end

  def down
    remove_column :account_collaborator_invites, :access_level
    remove_column :account_users, :access_level
  end
end
