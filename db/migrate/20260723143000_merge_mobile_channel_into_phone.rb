class MergeMobileChannelIntoPhone < ActiveRecord::Migration[8.1]
  # The "mobile" channel type (1) was redundant with "phone" (0). Collapse any
  # existing mobile channels into phone before the enum value is removed.
  def up
    execute "UPDATE contact_channels SET channel_type = 0 WHERE channel_type = 1"
  end

  def down
    # Irreversible: mobile and phone are indistinguishable once merged.
  end
end
