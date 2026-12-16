module ApplicationHelper
  include Pagy::Frontend

  # Admin sidebar link. A section stays active on its nested pages (a diagnostic's detail keeps "Diagnostics" active).
  def nav_link_class(path)
    base = "flex min-h-11 items-center rounded-[10px] px-3 text-[15px] transition-colors duration-150 focus:outline-none focus-visible:ring-2 focus-visible:ring-primary"
    inactive = "text-ink-700 hover:bg-secondary-100 hover:text-secondary"
    active = "bg-secondary font-semibold text-white"
    [ base, (nav_link_active?(path) ? active : inactive) ].join(" ")
  end

  def nav_link_active?(path)
    return false if path == "#"

    current_page?(path) || (path != admin_root_path && request.path.start_with?("#{path}/"))
  end
end
