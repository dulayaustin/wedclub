# frozen_string_literal: true

class Views::RsvpPages::Show < Views::Base
  def initialize(form:)
    @form = form
  end

  def view_template
    render Views::Layouts::Sidebar::Event.new(title: "RSVP Settings") do
      Card(class: "max-w-xl") do
        CardHeader do
          CardTitle { "RSVP Page" }
          CardDescription { "Let guests reply to your invitation online. Their answers go straight to your guest list." }
        end
        CardContent { render @form }
      end
    end
  end
end
