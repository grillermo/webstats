class Api::V1::EventsController < Api::V1::BaseController
  def create
    event = Ahoy::Event.create!(event_attributes)

    render json: { id: event.id, name: event.name }, status: :created
  end

  private

  def event_attributes
    permit_strict_attributes(Ahoy::Event, :event)
  end
end
