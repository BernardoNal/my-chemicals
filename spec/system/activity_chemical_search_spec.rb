require "rails_helper"

RSpec.describe "Activity chemical selection", type: :system do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :activities, :activity_chemicals, :chemicals

  before do
    driven_by :selenium, using: :headless_chrome
    sign_in users(:henrique)
    activities(:one).update!(resources: "Trator")
    visit activity_path(activities(:one))
  end

  it "excludes attached chemicals and preserves a selection after validation fails" do
    form = find("form[action='#{activity_activity_chemicals_path(activities(:one))}']")
    field = form.find('[role="combobox"]')
    fill_in "Quantidade", with: "0"

    field.set("Vor")
    expect(page).to have_text("Nenhum resultado encontrado.")

    field.set("Zet")
    option = find('[role="option"]', text: "Zeta (1L)")
    option.click

    expect(field.value).to eq("Zeta (1L)")
    expect(form.find('input[name="activity_chemical[chemical_id]"]', visible: false).value).to eq(
      chemicals(:three).id.to_s
    )

    within(form) do
      click_button "Adicionar"
    end

    expect(page).to have_css('[role="combobox"][value="Zeta (1L)"]')
    expect(find('input[name="activity_chemical[chemical_id]"]', visible: false).value).to eq(
      chemicals(:three).id.to_s
    )
  end
end
