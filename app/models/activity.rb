# == Schema Information
#
# Table name: activities
#
#  id             :bigint           not null, primary key
#  body           :string
#  data           :jsonb            not null
#  kind           :integer          not null
#  reference_date :date
#  subject_type   :string           not null
#  title          :string           not null
#  url            :string
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  account_id     :bigint           not null
#  actor_id       :bigint
#  subject_id     :bigint           not null
#
# Indexes
#
#  index_activities_on_account_and_payment_milestone  (account_id,subject_type,subject_id,kind) UNIQUE WHERE (kind = ANY (ARRAY[0, 1, 2]))
#  index_activities_on_account_id                     (account_id)
#  index_activities_on_account_id_and_created_at      (account_id,created_at)
#  index_activities_on_actor_id                       (actor_id)
#  index_activities_on_subject                        (subject_type,subject_id)
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (actor_id => users.id)
#
class Activity < ApplicationRecord
  # One thing that happened, recorded once per account; Notifications fan it out
  # to the users who should hear about it. `title`/`body`/`url` are stored
  # already rendered so an activity stays a snapshot — renaming a supplier must
  # not rewrite last month's alert, and the bell renders without loading every
  # subject.

  # One-shot per subject, enforced by a partial unique index — keep the index
  # predicate in the migration in sync with these values.
  PAYMENT_MILESTONE_KINDS = %w[payment_due_soon payment_due_today payment_overdue].freeze

  belongs_to :account
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :subject, polymorphic: true

  has_many :notifications, dependent: :destroy

  enum :kind, { payment_due_soon: 0, payment_due_today: 1, payment_overdue: 2 }, prefix: true

  validates :title, presence: true

  scope :recent,             -> { order(created_at: :desc) }
  scope :payment_milestones, -> { where(kind: PAYMENT_MILESTONE_KINDS) }

  # `actor` check catches an unsaved record whose association isn't yet flushed
  # to the foreign key.
  def system? = actor_id.nil? && actor.nil?

  # Fans this activity out to the given users, skipping anyone already notified.
  def notify!(users)
    users.filter_map do |user|
      notifications.create!(user: user, account: account)
    rescue ActiveRecord::RecordNotUnique
      nil
    end
  end
end
