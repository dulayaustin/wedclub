class RenumberChannelTypeEnum < ActiveRecord::Migration[8.1]
  # Close the gap left by removing the "mobile" type (was 1) so channel_type
  # values are contiguous. Everything from email (2) up shifts down by one;
  # phone (0) is unchanged.
  def up
    execute "UPDATE contact_channels SET channel_type = channel_type - 1 WHERE channel_type >= 2"
  end

  def down
    execute "UPDATE contact_channels SET channel_type = channel_type + 1 WHERE channel_type >= 1"
  end
end
