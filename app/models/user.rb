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
  # Include default devise modules. Others available are:
  # :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable

  has_many :account_users, dependent: :destroy
  has_many :accounts, through: :account_users
  has_many :sent_collaborator_invites, class_name: "AccountCollaboratorInvite",
           foreign_key: :inviter_id, dependent: :destroy
  has_many :accepted_collaborator_invites, class_name: "AccountCollaboratorInvite",
           foreign_key: :accepted_by_id, dependent: :nullify
  has_many :notifications, dependent: :destroy
  has_many :caused_activities, class_name: "Activity",
           foreign_key: :actor_id, dependent: :nullify

  normalizes :phone, with: ->(phone) { phone.strip.presence }

  validates :first_name, presence: true
  validates :last_name, presence: true

  def full_name
    "#{first_name} #{last_name}"
  end

  private

  # Deliver Devise emails (e.g. confirmation instructions) via a background job so
  # SMTP isn't performed inline inside the registration transaction. solid_queue
  # shares this database, so the enqueue rolls back cleanly if the transaction aborts.
  def send_devise_notification(notification, *args)
    devise_mailer.send(notification, self, *args).deliver_later
  end
end
