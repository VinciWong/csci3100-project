class ApplicationController < ActionController::Base
  include Pundit::Authorization

  before_action :configure_permitted_parameters, if: :devise_controller?

  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  rescue_from Item::InvalidTransition, with: :invalid_transition

  helper_method :staff?

  private

  def staff?
    current_user&.staff?
  end

  # Server-side authorization failure (including direct URL / crafted requests).
  def forbidden
    respond_to do |format|
      format.html { render "errors/forbidden", status: :forbidden }
      format.any { head :forbidden }
    end
  end

  def invalid_transition(error)
    redirect_back fallback_location: root_path, alert: error.message, status: :see_other
  end

  def configure_permitted_parameters
    # Public sign-up always creates a claimant: role and facility are never accepted from the form.
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :name ])
  end

  def after_sign_in_path_for(resource)
    stored_location_for(resource) || (resource.staff? ? staff_dashboard_path : root_path)
  end
end
