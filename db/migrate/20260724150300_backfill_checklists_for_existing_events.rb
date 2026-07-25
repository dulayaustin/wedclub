class BackfillChecklistsForExistingEvents < ActiveRecord::Migration[8.1]
  def up
    Event.find_each do |event|
      Checklist::DEFAULT_CHECKLISTS.each do |name|
        event.checklists.find_or_create_by!(name: name)
      end
    end
  end

  def down
    # No-op: cannot distinguish backfilled defaults from user-created checklists.
  end
end
