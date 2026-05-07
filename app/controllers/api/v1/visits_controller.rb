class Api::V1::VisitsController < Api::V1::BaseController
  def create
    visit = Ahoy::Visit.create!(visit_attributes)

    render json: { id: visit.id, visit_token: visit.visit_token }, status: :created
  end

  private

  def visit_attributes
    permit_strict_attributes(Ahoy::Visit, :visit)
  end
end
