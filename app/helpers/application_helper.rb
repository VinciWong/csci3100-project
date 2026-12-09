module ApplicationHelper
  STATUS_LABELS = {
    "available" => "Available",
    "claim_pending" => "Claim pending",
    "collected" => "Collected",
    "pending" => "Pending",
    "approved" => "Approved",
    "rejected" => "Rejected"
  }.freeze

  def status_label(status)
    STATUS_LABELS.fetch(status.to_s, status.to_s.humanize)
  end

  def status_badge(status)
    tag.span(status_label(status), class: "badge badge-#{status.to_s.dasherize}")
  end

  CATEGORY_COLORS = {
    "Electronics" => "#4a7bd8", "Bags" => "#e8973f", "Wallets & Cards" => "#e6dc5a",
    "Keys" => "#8f7fb3", "Clothing" => "#dca9d4", "Bottles" => "#9bd04a",
    "Books & Stationery" => "#4a4a4a", "Accessories" => "#e8652f",
    "Sports Equipment" => "#3cb0a0", "Other" => "#b0b5bd"
  }.freeze

  def category_color(category)
    CATEGORY_COLORS.fetch(category, "#b0b5bd")
  end

  # A single-choice filter pill: a radio button styled as a chip (works without JavaScript).
  def filter_chip(name, value, label, current, dot: nil)
    id = "#{name}_#{value.to_s.parameterize.presence || 'all'}"
    tag.label(class: "chip", for: id) do
      radio_button_tag(name, value, current.to_s == value.to_s, id: id) +
        tag.span do
          safe_join([ (tag.i(class: "dot", style: "background: #{dot}") if dot), label ].compact)
        end
    end
  end

  # Coloured letter tile shown on item cards, item pages and the dashboard.
  def item_tile(item)
    tag.span(item.title.to_s.strip.first.to_s.upcase.presence || "?",
             class: "tile", style: "--c: #{category_color(item.category)}", "aria-hidden": true)
  end

  ITEM_STEPS = [
    [ "available", "Logged by staff and waiting for its owner" ],
    [ "claim_pending", "Claims are being checked by facility staff" ],
    [ "collected", "Returned to its owner" ]
  ].freeze

  # Progress tracker: Available -> Claim pending -> Collected.
  def item_steps(item)
    current = ITEM_STEPS.index { |status, _| status == item.status }
    items = ITEM_STEPS.each_with_index.map do |(status, hint), n|
      state = if n < current then "done" elsif n == current then "now" end
      tag.li(class: state) do
        safe_join([
          tag.span(n < current ? "✓" : (n + 1).to_s, class: "step-dot"),
          tag.b(status_label(status)),
          tag.small(hint)
        ])
      end
    end
    tag.ol(safe_join(items), class: "steps", "aria-label": "Item progress")
  end

  def initials(name)
    name.to_s.split.map { |w| w[0] }.first(2).join.upcase
  end

  def nav_link(label, path)
    link_to label, path, class: ("active" if current_page?(path))
  end
end