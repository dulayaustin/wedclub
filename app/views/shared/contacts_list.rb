# frozen_string_literal: true

class Views::Shared::ContactsList < Views::Base
  # Channel types whose value is a phone number we can link via tel:
  PHONE_CHANNELS = ContactChannel::PHONE_CHANNELS

  def initialize(contactable:)
    @contactable = contactable
    @persons     = contactable.contact_persons.includes(:contact_channels).to_a
  end

  def view_template
    Card do
      CardHeader do
        CardTitle { "Contact Persons" }
      end
      CardContent(class: "space-y-3") do
        if @persons.any?
          @persons.each { |person| render_person(person) }
        else
          p(class: "text-sm text-muted-foreground") { "No contacts yet." }
        end
      end
    end
  end

  private

  def render_person(person)
    Card(class: "shadow-none bg-muted/30 p-3") do
      div(class: "flex flex-wrap items-center gap-2 mb-1") do
        span(class: "text-base font-medium") { person.name }
        Badge(variant: :outline) { person.role } if person.role.present?
        Badge(variant: :success) { "Primary" } if person.is_primary?
      end

      channels = person.contact_channels
      if channels.any?
        div(class: "space-y-0.5") do
          channels.each { |channel| render_channel(channel) }
        end
      end
    end
  end

  def render_channel(channel)
    div(class: "flex items-baseline gap-2 text-sm") do
      span(class: "text-sm text-muted-foreground w-24 shrink-0") { channel.channel_type.humanize }
      render_channel_value(channel)
    end
  end

  def render_channel_value(channel)
    href = channel_href(channel)
    if href
      a(href: href, target: "_blank", class: "underline hover:text-foreground") { channel.value }
    else
      span { channel.value }
    end
  end

  def channel_href(channel)
    case channel.channel_type
    when *PHONE_CHANNELS then "tel:#{channel.value.delete(' ')}"
    when "email"         then "mailto:#{channel.value}"
    when "website"       then external_url(channel.value)
    end
  end

  def external_url(value)
    value.match?(%r{\Ahttps?://}) ? value : "https://#{value}"
  end
end
