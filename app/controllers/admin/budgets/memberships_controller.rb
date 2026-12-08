# Adds people to a budget, switches them between member and budget admin, and
# removes them, from the budget's page on Manage budgets
# (Admin::BudgetsController#edit). BudgetMembership refuses to demote or
# remove a budget's last admin.
class Admin::Budgets::MembershipsController < Admin::BaseController
  before_action :set_budget
  before_action :set_membership, only: %i[update destroy]

  def create
    user = User.find_by(id: params[:user_id])
    return redirect_to_budget(error: "Choose someone to add") unless user

    membership = @budget.memberships.build(user:, access_level: params[:admin] == "1" ? :admin : :normal)
    if membership.save
      redirect_to_budget(success: "Added #{user.full_name} as #{role(membership)}")
    elsif membership.errors.of_kind?(:user_id, :taken)
      already_a_member(user)
    else
      redirect_to_budget(error: membership.errors.full_messages.to_sentence)
    end
  rescue ActiveRecord::RecordNotUnique
    # A double submit that raced past the uniqueness validation.
    already_a_member(user)
  end

  # Only the access level, and only here: never from params a member submits.
  def update
    if @membership.update(access_level: params.require(:access_level))
      redirect_to_budget(success: "#{@membership.user.full_name} is now #{role(@membership)}")
    else
      redirect_to_budget(error: @membership.errors.full_messages.to_sentence)
    end
  end

  def destroy
    if @membership.destroy
      redirect_to_budget(success: "Removed #{@membership.user.full_name}")
    else
      redirect_to_budget(error: @membership.errors.full_messages.to_sentence)
    end
  end

  private

  def set_budget
    @budget = Budget.find(params[:budget_id])
  end

  # Through the budget, so a membership from another budget is a 404.
  def set_membership
    @membership = @budget.memberships.find(params[:id])
  end

  def role(membership)
    membership.admin? ? "an admin" : "a member"
  end

  def already_a_member(user)
    redirect_to_budget(warning: "#{user.full_name} is already a member")
  end

  def redirect_to_budget(**flash)
    redirect_to edit_admin_budget_path(@budget), **flash
  end
end
