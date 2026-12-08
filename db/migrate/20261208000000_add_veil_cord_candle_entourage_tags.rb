class AddVeilCordCandleEntourageTags < ActiveRecord::Migration[8.1]
  NEW_TAGS = [ "Veil", "Cord", "Candle" ].freeze

  def up
    tag_values = NEW_TAGS.map { |name| connection.quote(name) }.join(", ")
    execute <<~SQL
      INSERT INTO entourage_tags (event_id, name, created_at, updated_at)
      SELECT events.id, tag.name, NOW(), NOW()
      FROM events
      CROSS JOIN unnest(ARRAY[#{tag_values}]) WITH ORDINALITY AS tag(name, ordinal)
      WHERE NOT EXISTS (
        SELECT 1 FROM entourage_tags existing_tags
        WHERE existing_tags.event_id = events.id
          AND lower(trim(existing_tags.name)) = lower(tag.name)
      )
      ORDER BY events.id, tag.ordinal
      ON CONFLICT (event_id, name) DO NOTHING
    SQL
  end

  def down
  end
end
