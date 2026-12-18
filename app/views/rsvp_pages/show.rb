# frozen_string_literal: true

class Views::RsvpPages::Show < Views::Base
  def initialize(form:, share_card:)
    @form = form
    @share_card = share_card
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "RSVP Settings") do
      div(class: "grid items-start gap-6 xl:grid-cols-[minmax(0,3fr)_minmax(0,2fr)]") do
        Card do
          CardHeader do
            CardTitle { "RSVP Page" }
            CardDescription { "Let guests reply to your invitation online. Their answers go straight to your guest list." }
          end
          CardContent { render @form }
        end
        render @share_card
      end
    end
  end
end
