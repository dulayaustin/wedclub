# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  confirmation_sent_at   :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  first_name             :string           not null
#  last_name              :string           not null
#  phone                  :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  sort_preferences       :jsonb            not null
#  terms_accepted_at      :datetime
#  unconfirmed_email      :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
class User < ApplicationRecord
  include HasAddress

  ALLOWED_AVATAR_CONTENT_TYPES = %w[image/jpeg image/png image/gif image/webp image/heic].freeze
  MAX_AVATAR_BYTE_SIZE = 5.megabytes

  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable

  has_one_attached :avatar

  has_many :account_users, dependent: :destroy
  has_many :accounts, through: :account_users
  has_many :event_members, dependent: :destroy
  has_many :sent_collaborator_invites, class_name: "AccountCollaboratorInvite",
           foreign_key: :inviter_id, dependent: :destroy
  has_many :accepted_collaborator_invites, class_name: "AccountCollaboratorInvite",
           foreign_key: :accepted_by_id, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :email_subscriptions, dependent: :destroy
  has_many :caused_activities, class_name: "Activity",
           foreign_key: :actor_id, dependent: :nullify

  attribute :terms_accepted, :boolean

  normalizes :phone, with: ->(phone) { phone.strip.presence }

  before_create :record_terms_acceptance, if: :terms_accepted

  validates :first_name, presence: true
  validates :last_name, presence: true
  validates :terms_accepted, acceptance: { message: "must be accepted to create an account" }, on: :create
  validate  :avatar_content_type, if: -> { avatar.attached? }
  validate  :avatar_byte_size,    if: -> { avatar.attached? }

  def full_name
    "#{first_name} #{last_name}"
  end

  def sort_preference(resource)
    sort_preferences[resource.to_s]
  end

  def remember_sort_preference(resource, column:, direction:)
    preference = { "column" => column, "direction" => direction }
    return if sort_preference(resource) == preference

    update_column(:sort_preferences, sort_preferences.merge(resource.to_s => preference))
  end

  def forget_sort_preference(resource)
    return unless sort_preferences.key?(resource.to_s)

    update_column(:sort_preferences, sort_preferences.except(resource.to_s))
  end

  def owned_accounts
    accounts.where(account_users: { owner: true })
  end

  def shared_owned_accounts
    owned_accounts.where(id: AccountUser.group(:account_id).having("COUNT(*) > 1").select(:account_id))
  end

  def initials
    "#{first_name.to_s.first}#{last_name.to_s.first}".upcase
  end

  private

  def record_terms_acceptance
    self.terms_accepted_at = Time.current
  end

  def avatar_content_type
    return if ALLOWED_AVATAR_CONTENT_TYPES.include?(avatar.content_type)

    errors.add(:avatar, "must be an image")
  end

  def avatar_byte_size
    return if avatar.byte_size <= MAX_AVATAR_BYTE_SIZE

    errors.add(:avatar, "must be smaller than #{MAX_AVATAR_BYTE_SIZE / 1.megabyte}MB")
  end

  # Deliver Devise emails (e.g. confirmation instructions) via a background job so
  # SMTP isn't performed inline inside the registration transaction. solid_queue
  # shares this database, so the enqueue rolls back cleanly if the transaction aborts.
  def send_devise_notification(notification, *args)
    devise_mailer.send(notification, self, *args).deliver_later
  end
end
