module Admin::DashboardHelper
  # Literal class names so Tailwind detects them.
  STATUS_SEGMENT_CLASSES = {
    "paid"            => "bg-disc-s",
    "completed"       => "bg-secondary-700",
    "pending_payment" => "bg-highlight",
    "in_progress"     => "bg-secondary-400"
  }.freeze

  PROVIDER_BAR_CLASSES = {
    "pawapay" => "bg-highlight",
    "stripe"  => "bg-secondary"
  }.freeze

  LEVEL_BAR_CLASSES = {
    "tres_forte" => "bg-disc-s",
    "forte"      => "bg-secondary-600",
    "a_explorer" => "bg-highlight"
  }.freeze

  def dashboard_percent(value)
    value.nil? ? "—" : "#{value} %"
  end

  def dashboard_share(part, total)
    total.to_i.zero? ? 0 : (part * 100.0 / total).round
  end

  # "aujourd'hui 14:12", "hier 18:22", then the short date and time.
  def dashboard_started_at(time)
    time = time.in_time_zone
    day = time.to_date
    hour = l(time, format: "%H:%M")
    if day == Date.current
      t("admin.dashboard.recent.today", time: hour)
    elsif day == Date.yesterday
      t("admin.dashboard.recent.yesterday", time: hour)
    else
      l(time, format: :short)
    end
  end
end
