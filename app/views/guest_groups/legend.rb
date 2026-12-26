# frozen_string_literal: true

class Views::GuestGroups::Legend < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-legend"

  def initialize(guest_group:, rsvp_tally: Guests::GroupRsvpTallies::Tally.new)
    @guest_group = guest_group
    @rsvp_tally = rsvp_tally
  end

  def view_template
    tbody(id: self.class.dom_id(@guest_group), data: { search_highlight_target: "record" }) do
      tr do
        td(colspan: "10", class: "relative h-10 p-0") do
          div(class: "absolute inset-x-3 bottom-0 z-10 flex translate-y-1/2 items-center justify-between gap-2") do
            div(class: "flex min-w-0 items-baseline gap-2 bg-background px-2") do
              h3(class: "truncate text-sm font-semibold text-primary", data: { search_text: "" }) { @guest_group.name }
              render Views::GuestGroups::RsvpSummary.new(guest_group: @guest_group, tally: @rsvp_tally)
            end
            render_actions unless limited_access?
          end
        end
      end
    end
  end

  private

  def render_actions
    div(class: "flex shrink-0 items-center gap-0.5 bg-background px-1") do
      add_guest_sheet
      leader_dialog
      edit_sheet
      delete_dialog
    end
  end

  def add_guest_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::GuestGroups::AddGuestPanel.frame_id(@guest_group),
      src:      guest_group_guests_path(@guest_group),
      title:    "Add Guest to #{@guest_group.name}"
    ) do
      SheetTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "size-7", aria: { label: "Add guest to group #{@guest_group.name}" }) do
              heroicon "plus", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Add guest" }
        end
      end
    end
  end

  def leader_dialog
    render Views::Shared::DialogFrame.new(
      frame_id:    Views::GuestGroups::LeaderForm.frame_id(@guest_group),
      src:         edit_guest_group_leader_path(@guest_group),
      title:       "Assign Leader",
      description: "The group leader handles the RSVPs of all members within #{@guest_group.name}."
    ) do
      DialogTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "size-7", aria: { label: "Assign leader to group #{@guest_group.name}" }) do
              heroicon "user-circle", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Assign leader" }
        end
      end
    end
  end

  def edit_sheet
    render Views::Shared::SheetFrame.new(
      frame_id: Views::GuestGroups::Form.frame_id(@guest_group),
      src:      edit_guest_group_path(@guest_group),
      title:    "Edit Group"
    ) do
      SheetTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "size-7", aria: { label: "Edit group #{@guest_group.name}" }) do
              heroicon "pencil-square", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Edit group" }
        end
      end
    end
  end

  def delete_dialog
    AlertDialog do
      AlertDialogTrigger do
        Tooltip do
          TooltipTrigger do
            Button(variant: :ghost, size: :sm, icon: true, class: "size-7 text-destructive hover:text-destructive",
                   aria: { label: "Delete group #{@guest_group.name}" }) do
              heroicon "trash", variant: :outline, options: { class: "size-4" }
            end
          end
          TooltipContent { "Delete group" }
        end
      end
      AlertDialogContent do
        AlertDialogHeader do
          AlertDialogTitle { "Delete group?" }
          AlertDialogDescription { "\"#{@guest_group.name}\" will be deleted. Its guests are kept and moved out of the group." }
        end
        AlertDialogFooter do
          AlertDialogCancel(size: :sm) { "Cancel" }
          Form(action: guest_group_path(@guest_group), method: :post,
               data: { action: "turbo:submit-end->ruby-ui--alert-dialog#dismiss" }) do
            input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
            input(type: :hidden, name: "_method", value: "delete")
            Button(type: :submit, variant: :destructive, size: :sm) { "Delete" }
          end
        end
      end
    end
  end
end
