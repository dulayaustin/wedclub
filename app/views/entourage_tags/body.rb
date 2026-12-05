# frozen_string_literal: true

class Views::EntourageTags::Body < Views::Base
  def self.table_body_dom_id = "entourage-tags-table-body"

  def initialize(entourage_tags:)
    @entourage_tags = entourage_tags
  end

  def view_template
    div(class: "flex items-start justify-between mb-6") do
      div do
        Heading(level: 2) { "Entourage Tags" }
        Text(size: "2", weight: "muted") { "Mark guests with their entourage roles" }
      end

      unless limited_access?
        render Views::Shared::SheetFrame.new(
          frame_id: Views::EntourageTags::Form.frame_id(EntourageTag.new),
          src:      new_entourage_tag_path,
          title:    "Add Entourage Tag"
        ) do
          SheetTrigger do
            Button(variant: :primary) { "Add Tag" }
          end
        end
      end
    end

    Table do
      TableHeader do
        TableRow do
          TableHead { "Name" }
          TableHead(class: "w-32") { "Guests" }
          TableHead(class: "w-px") do
            span(class: "sr-only") { "Actions" }
          end
        end
      end
      TableBody(id: self.class.table_body_dom_id) do
        if @entourage_tags.any?
          @entourage_tags.each do |entourage_tag|
            render Views::EntourageTags::Row.new(entourage_tag: entourage_tag)
          end
        else
          render Views::EntourageTags::EmptyRow.new
        end
      end
    end
  end
end
