# frozen_string_literal: true

class Views::EventVenues::ShowHeader < Views::Base
  def initialize(event_venue:)
    @event_venue = event_venue
  end

  def view_template
    div(id: self.class.dom_id(@event_venue), class: "flex items-start justify-between gap-3") do
      div(class: "flex flex-wrap items-center gap-3 min-w-0") do
        Heading(level: 1) { @event_venue.name }
        Badge(variant: :outline) { @event_venue.role.humanize }
        Badge(variant: :outline) { @event_venue.venue_type.humanize } if @event_venue.venue_type
        Badge(variant: status_badge_variant) { @event_venue.status.humanize }
      end

      unless @event_venue.status_cancelled?
        div(class: "flex items-center gap-2") do
          div(class: "hidden sm:flex items-center gap-2") do
            edit_sheet(form_id: "#{Views::EventVenues::Form.dom_id(@event_venue)}-desktop") do
              SheetTrigger do
                Button(class: "gap-1.5") do
                  heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
                  plain "Edit"
                end
              end
            end

            if @event_venue.status_booked?
              contract_sheet(form_id: "#{Views::Shared::ContractForm.dom_id(@event_venue)}-desktop") do
                SheetTrigger do
                  Button(variant: :outline, class: "gap-1.5") do
                    heroicon "document-text", variant: :outline, options: { class: "size-4" }
                    plain "Contract"
                  end
                end
              end
            end

            packages_sheet(form_id: "#{Views::Shared::PackagesForm.dom_id(@event_venue)}-desktop") do
              SheetTrigger do
                Button(variant: :outline, class: "gap-1.5") do
                  heroicon "rectangle-stack", variant: :outline, options: { class: "size-4" }
                  plain "Packages"
                end
              end
            end

            contacts_sheet(scope: "event-venue-contacts-#{@event_venue.id}-desktop") do
              SheetTrigger do
                Button(variant: :outline, class: "gap-1.5") do
                  heroicon "user-group", variant: :outline, options: { class: "size-4" }
                  plain "Contact Persons"
                end
              end
            end
          end

          div(class: "sm:hidden") do
            DropdownMenu do
              DropdownMenuTrigger do
                Button(variant: :ghost, icon: true, aria: { label: "Actions" }) do
                  heroicon "ellipsis-vertical", variant: :outline, options: { class: "size-4" }
                end
              end
              DropdownMenuContent do
                edit_sheet(form_id: "#{Views::EventVenues::Form.dom_id(@event_venue)}-mobile") do
                  menu_sheet_trigger("pencil-square") { "Edit" }
                end

                if @event_venue.status_booked?
                  contract_sheet(form_id: "#{Views::Shared::ContractForm.dom_id(@event_venue)}-mobile") do
                    menu_sheet_trigger("document-text") { "Contract & Payment Terms" }
                  end
                end

                packages_sheet(form_id: "#{Views::Shared::PackagesForm.dom_id(@event_venue)}-mobile") do
                  menu_sheet_trigger("rectangle-stack") { "Packages" }
                end

                contacts_sheet(scope: "event-venue-contacts-#{@event_venue.id}-mobile") do
                  menu_sheet_trigger("user-group") { "Contact Persons" }
                end
              end
            end
          end
        end
      end
    end
  end

  def self.dom_id(event_venue) = "event-venue-header-#{event_venue.id}"

  private

  def edit_sheet(form_id:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Edit Venue Assignment" }
        end
        SheetMiddle do
          render Views::EventVenues::Form.new(
            event_venue:     @event_venue,
            available_roles: available_roles_for_edit,
            sheet_mode:      true,
            form_id:         form_id
          )
        end
      end
    end
  end

  def contract_sheet(form_id:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Contract & Payment Terms" }
        end
        SheetMiddle do
          render Views::Shared::ContractForm.new(
            payable:      @event_venue,
            parent_param: "event_venue",
            form_url:     event_venue_contracts_path(@event_venue),
            form_id:      form_id
          )
        end
      end
    end
  end

  def packages_sheet(form_id:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Packages" }
        end
        SheetMiddle do
          render Views::Shared::PackagesForm.new(
            payable:      @event_venue,
            parent_param: "event_venue",
            form_url:     event_venue_packages_path(@event_venue),
            form_id:      form_id
          )
        end
      end
    end
  end

  def contacts_sheet(scope:, &trigger)
    Sheet do
      trigger.call
      SheetContent(side: :right, class: "sm:max-w-lg") do
        SheetHeader do
          SheetTitle { "Contact Persons" }
        end
        SheetMiddle do
          render Views::Shared::ContactPersonsList.new(
            contactable: @event_venue,
            scope:       scope
          )
        end
      end
    end
  end

  # Sheet trigger styled as a dropdown-menu row (opens the sheet and closes the menu).
  def menu_sheet_trigger(icon, &label)
    SheetTrigger(
      class: "flex w-full cursor-pointer select-none items-center gap-2 rounded-sm px-2 py-1.5 text-sm hover:bg-accent hover:text-accent-foreground",
      data:  { action: "click->ruby-ui--sheet#open click->ruby-ui--dropdown-menu#close" }
    ) do
      heroicon icon, variant: :outline, options: { class: "size-4" }
      plain label.call
    end
  end

  def status_badge_variant
    case @event_venue.status
    when "prospective" then :sky
    when "booked"      then :success
    when "cancelled"   then :destructive
    else :outline
    end
  end

  def available_roles_for_edit
    taken = @event_venue.event.event_venues.where.not(id: @event_venue.id).pluck(:role)
    EventVenue.roles.keys.reject { |r| taken.include?(r) }
  end
end
