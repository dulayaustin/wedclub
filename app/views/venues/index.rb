# frozen_string_literal: true

class Views::Venues::Index < Views::Base
  def initialize(venues:)
    @venues = venues
  end

  def view_template
    render Views::Layouts::Sidebar::Account.new do
      div(class: "flex items-center justify-between mb-6") do
        Heading(level: 1) { "Venues" }

        if current_account_owner?
          Sheet do
            SheetTrigger do
              Button(variant: :primary) { "Add Venue" }
            end
            SheetContent(side: :right, class: "sm:max-w-lg") do
              SheetHeader do
                SheetTitle { "Add Venue" }
              end
              SheetMiddle do
                render Views::Venues::Form.new(
                  venue: Venue.new,
                  sheet_mode: true,
                  form_id: "venue-add-form"
                )
              end
            end
          end
        end
      end

      Table do
        TableHeader do
          TableRow do
            TableHead { "Name" }
            TableHead { "Type" }
            TableHead { "City" }
            TableHead { "Country" }
            TableHead { "Actions" }
          end
        end
        TableBody(id: "venues-table-body") do
          if @venues.any?
            @venues.each do |venue|
              render Views::Venues::Row.new(venue: venue)
            end
          else
            render Views::Venues::EmptyRow.new
          end
        end
      end
    end
  end
end
