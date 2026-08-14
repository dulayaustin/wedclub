# == Schema Information
#
# Table name: notifications
#
#  id          :bigint           not null, primary key
#  emailed_at  :datetime
#  read_at     :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  account_id  :bigint           not null
#  activity_id :bigint           not null
#  user_id     :bigint           not null
#
# Indexes
#
#  index_notifications_on_account_id                          (account_id)
#  index_notifications_on_account_id_pending_email            (account_id) WHERE (emailed_at IS NULL)
#  index_notifications_on_activity_id                         (activity_id)
#  index_notifications_on_user_id                             (user_id)
#  index_notifications_on_user_id_and_account_id_and_read_at  (user_id,account_id,read_at)
#  index_notifications_on_user_id_and_activity_id             (user_id,activity_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (account_id => accounts.id)
#  fk_rails_...  (activity_id => activities.id)
#  fk_rails_...  (user_id => users.id)
#
class Notification < ApplicationRecord
  # Delivery of an Activity to one user, plus that user's read state; all
  # content lives on the activity.

  belongs_to :user
  belongs_to :account
  belongs_to :activity

  delegate :title, :body, :url, :kind, :kind_payment_overdue?, :actor, :subject,
           :reference_date, :data, to: :activity

  scope :unread,        -> { where(read_at: nil) }
  scope :pending_email, -> { where(emailed_at: nil) }
  scope :recent, -> { joins(:activity).merge(Activity.recent) }
  scope :with_content, -> { includes(activity: :actor) }

  def read? = read_at.present?

  def mark_as_read! = update!(read_at: Time.current)
end
