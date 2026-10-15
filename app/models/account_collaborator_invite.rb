# == Schema Information
#
# Table name: account_collaborator_invites
#
#  id             :bigint           not null, primary key
#  accepted_at    :datetime
#  access_level   :integer          default("full"), not null
#  email          :string           not null
#  expires_at     :datetime         not null
#  role           :integer          default("coordinator"), not null
#  token          :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  accepted_by_id :bigint
#  account_id     :bigint           not null
#  inviter_id     :bigint           not null
#
# Indexes
#
#  index_account_collaborator_invites_on_accepted_by_id     (accepted_by_id)
#  index_account_collaborator_invites_on_account_id         (account_id)
#  index_account_collaborator_invites_on_inviter_id         (inviter_id)
#  index_account_collaborator_invites_on_token              (token) UNIQUE
#  index_collaborator_invites_on_pending_email_per_account  (account_id,email) UNIQUE WHERE (accepted_at IS NULL)
#
# Foreign Keys
#
#  fk_rails_...  (accepted_by_id => users.id)
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (inviter_id => users.id)
#
class AccountCollaboratorInvite < ApplicationRecord
  EXPIRES_IN = 14.days

  belongs_to :account
  belongs_to :inviter, class_name: "User"
  belongs_to :accepted_by, class_name: "User", optional: true

  enum :role, { coordinator: 0, bride: 1, groom: 2 }
  enum :access_level, { full: 0, limited: 1 }, prefix: true, validate: true

  has_secure_token :token

  scope :pending, -> { where(accepted_at: nil).where("expires_at > ?", Time.current) }

  before_validation :normalize_email
  before_validation :set_expiry, on: :create

  validates :email, presence: true, format: { with: Devise.email_regexp }
  validates :role, presence: true
  validate :recipient_not_already_member, on: :create
  validate :role_offered_by_account

  def self.roles_for(account)
    account.business? ? %w[coordinator] : roles.keys
  end

  def self.default_access_level_for(role)
    role.to_s == "coordinator" ? "limited" : "full"
  end

  def expired?  = expires_at.present? && expires_at.past?
  def accepted? = accepted_at.present?
  def pending?  = !accepted? && !expired?

  private

  def normalize_email
    self.email = email.to_s.strip.downcase
  end

  def set_expiry
    self.expires_at ||= EXPIRES_IN.from_now
  end

  def role_offered_by_account
    return if role.blank? || account.nil?

    errors.add(:role, "is not available for this account") unless self.class.roles_for(account).include?(role)
  end

  def recipient_not_already_member
    return if email.blank? || account.nil?

    user = User.find_by(email: email)
    return if user.nil?

    if account.account_users.exists?(user: user)
      errors.add(:email, "is already a member of this account")
    end
  end
end
