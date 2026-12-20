# frozen_string_literal: true

class Views::GuestGroups::LeaderForm < Views::Base
  def self.dom_id(guest_group) = "guest-group-#{guest_group.id}-leader-form"

  def self.frame_id(guest_group) = "#{dom_id(guest_group)}-frame"

  def self.select_dom_id(guest_group) = "#{dom_id(guest_group)}-select"

  def initialize(guest_group:, members:)
    @guest_group = guest_group
    @members = members
  end

  def view_template
    Form(
      id:     self.class.dom_id(@guest_group),
      action: guest_group_leader_path(@guest_group),
      method: :post,
      class:  "space-y-4",
      data:   { controller: "turbo-dialog", action: "turbo:submit-end->turbo-dialog#closeOnSuccess" }
    ) do
      input(type: :hidden, name: "authenticity_token", value: form_authenticity_token, autocomplete: "off")
      input(type: :hidden, name: "_method", value: "patch")

      FormField do
        FormFieldLabel { "Leader" }
        if @members.empty?
          Text(size: "2", weight: "muted") { "Add guests to this group before assigning a leader." }
        else
          render_member_select
        end
        FormFieldError { @guest_group.errors[:leader].first }
      end

      Button(type: :submit, variant: :primary, class: "w-full", disabled: @members.empty?) { "Save Leader" }
    end
  end

  private

  def render_member_select
    Select do
      SelectInput(name: "guest_group[leader_id]", value: @guest_group.leader_id.to_s, id: select_dom_id)
      SelectTrigger do
        SelectValue(placeholder: "No leader", id: select_dom_id) { selected_member&.full_name }
      end
      SelectContent(outlet_id: select_dom_id) do
        SelectGroup do
          SelectItem(value: "") { "No leader" }
          @members.each do |member|
            SelectItem(value: member.id.to_s) { member.full_name }
          end
        end
      end
    end
  end

  def selected_member = @members.find { |member| member.id == @guest_group.leader_id }

  def select_dom_id = self.class.select_dom_id(@guest_group)
end
