# frozen_string_literal: true

# What a list shows when it has nothing in it: a small fan of tiles with the
# list's icon on the front one (in the brand accent), a title, one sentence
# on why it's empty or what to do, and any buttons from the block. Every
# list page renders one instead of an empty table or grid (see
# app/components/CLAUDE.md, "Empty states").
#
#   render Components::EmptyState.new(
#     icon: :wallet,
#     title: "No budgets yet",
#     description: "When someone adds you to a budget, it will show up here."
#   ) do
#     Link(href: admin_budgets_path) { "Create a budget" }
#   end
#
# icon:     a Lucide icon name as a symbol (:wallet, :user_plus; see
#           https://lucide.dev/icons, snake_cased).
# bordered: true (default) for a state that stands on the page: a dashed
#           outline with a soft brand glow. false inside a Card, so there's no
#           box inside a box.
class Components::EmptyState < Components::Base
  def initialize(icon:, title:, description:, bordered: true)
    @icon = PhlexIcons::Lucide.const_get(icon.to_s.camelize)
    @title = title
    @description = description
    @bordered = bordered
    super()
  end

  def view_template(&block)
    Empty(class: container_classes, data: { empty_state: true }) do
      EmptyHeader do
        EmptyMedia { tiles }
        # The page's <h1> is above, so the title is the next heading level.
        EmptyTitle(role: "heading", aria_level: 2, class: "font-semibold") { @title }
        EmptyDescription { @description }
      end
      EmptyContent(class: "flex-row flex-wrap justify-center") { yield } if block
    end
  end

  private

  def container_classes
    if @bordered
      "rounded-xl bg-[radial-gradient(60%_70%_at_50%_0%,var(--brand-muted),transparent_70%)]"
    else
      "border-0 p-6"
    end
  end

  # Two plain tiles fanned out behind a front tile that holds the icon.
  def tiles
    div(class: "relative h-21 w-30", aria_hidden: "true") do
      ghost_tile("left-0.5 -rotate-10")
      ghost_tile("right-0.5 rotate-10")
      div(class: "absolute top-0 left-7 grid size-16 place-items-center rounded-2xl border border-brand-border bg-card " \
                 "shadow-[0_6px_18px_-6px_color-mix(in_oklab,var(--brand)_45%,transparent)]") do
        div(class: "grid size-[50px] place-items-center rounded-[10px] bg-brand-muted text-brand") do
          render @icon.new(class: "size-7")
        end
      end
    end
  end

  def ghost_tile(position)
    div(class: "absolute top-4 size-[58px] rounded-2xl border bg-card opacity-90 shadow-sm #{position} " \
               "after:absolute after:inset-x-3 after:bottom-3.5 after:h-[5px] after:rounded-full after:bg-muted")
  end
end
