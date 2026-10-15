# == Schema Information
#
# Table name: account_users
#
#  id           :bigint           not null, primary key
#  access_level :integer          default("full"), not null
#  owner        :boolean          default(FALSE), not null
#  role         :integer          default("coordinator"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  account_id   :bigint           not null
#  user_id      :bigint           not null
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
  include MembershipAttributes

  belongs_to :account
  belongs_to :user

  def limited_access?
    !owner? && access_level_limited?
  end
end
