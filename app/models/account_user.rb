# == Schema Information
#
# Table name: account_users
#
#  id         :bigint           not null, primary key
#  owner      :boolean          default(FALSE), not null
#  role       :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  account_id :bigint           not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_account_users_on_account_id              (account_id)
#  index_account_users_on_account_id_and_user_id  (account_id,user_id) UNIQUE
#  index_account_users_on_one_owner_per_account   (account_id) UNIQUE WHERE owner
#  index_account_users_on_user_id                 (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (user_id => users.id)
#
class AccountUser < ApplicationRecord
  belongs_to :account
  belongs_to :user

  enum :role, { coordinator: 0, bride: 1, groom: 2 }

  def limited_access?
    coordinator? && !owner? && couple_owned_account?
  end

  private

  def couple_owned_account?
    owner_membership = account.owner_membership
    owner_membership.present? && (owner_membership.bride? || owner_membership.groom?)
  end
end
