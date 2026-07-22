module DetailDisplay
  # Icon-tile + label + value row used by the show pages' detail cards.
  def detail_item(label, icon:, value_class: "text-base", wrapper_class: "", &block)
    div(class: "flex items-start gap-3 #{wrapper_class}") do
      div(class: "flex size-9 shrink-0 items-center justify-center rounded-md bg-muted text-muted-foreground") do
        heroicon icon, variant: :outline, options: { class: "size-5" }
      end
      div(class: "min-w-0") do
        p(class: "text-sm font-medium text-muted-foreground") { label }
        p(class: "#{value_class} mt-0.5 break-words") { yield }
      end
    end
  end
end
