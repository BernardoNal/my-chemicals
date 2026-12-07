require "rails_helper"
require "timeout"

RSpec.describe "Searchable chemical selector", type: :system do
  include Devise::Test::IntegrationHelpers

  fixtures :users, :farms, :storages, :carts, :chemicals

  before do
    driven_by :selenium, using: :headless_chrome
    sign_in users(:henrique)
    visit cart_path(carts(:three), entry: "1")
  end

  it "searches remotely, selects a chemical, and clears the selection" do
    field = find('[role="combobox"]')
    fill_in "Quantidade", with: "1"
    field.set("Unknown chemical")
    click_button "Adicionar produto"

    expect(page).to have_text("Selecione um item da lista.")

    field.set("Vor")
    expect(page).not_to have_text("Selecione um item da lista.")

    option = find('[role="option"]', text: "Vorax (1L)")
    field.send_keys(:arrow_down)
    expect(page).to have_css('[role="option"]:focus', text: "Vorax (1L)")
    option.send_keys(:enter)

    expect(field.value).to eq("Vorax (1L)")
    expect(find('input[name="cart_chemical[chemical_id]"]', visible: false).value).to eq(chemicals(:one).id.to_s)
    expect(page).not_to have_text("Selecione um item da lista.")

    click_button "Limpar seleção"

    expect(field.value).to be_empty
    expect(find('input[name="cart_chemical[chemical_id]"]', visible: false).value).to be_empty
  end

  it "does not search remotely before two characters are entered" do
    page.execute_script(<<~JAVASCRIPT)
      window.searchableSelectFetchCalls = 0;
      window.fetch = () => {
        window.searchableSelectFetchCalls += 1;
        return Promise.resolve({ ok: true, json: () => Promise.resolve([]) });
      };
    JAVASCRIPT

    find('[role="combobox"]').set("V")

    expect(page).to have_text("Digite pelo menos 2 caracteres para buscar.")
    expect(page.evaluate_script("window.searchableSelectFetchCalls")).to eq(0)
  end

  it "filters local options without making a request" do
    page.execute_script(<<~JAVASCRIPT)
      const component = document.querySelector('[data-controller="searchable-select"]');
      component.dataset.searchableSelectModeValue = "local";
      component.dataset.searchableSelectOptionsValue = JSON.stringify([
        ["Óleo de Neem", 1],
        ["Nubank", 2]
      ]);
      window.searchableSelectFetchCalls = 0;
      window.fetch = (...args) => {
        window.searchableSelectFetchCalls += 1;
        return Promise.reject(new Error(`Unexpected fetch: ${args[0]}`));
      };
    JAVASCRIPT

    find('[role="combobox"]').set("oleo")

    option = find('[role="option"]', text: "Óleo de Neem")
    expect(page).not_to have_css('[role="option"]', text: "Nubank")
    option.click

    expect(find('[role="combobox"]').value).to eq("Óleo de Neem")
    expect(find('input[name="cart_chemical[chemical_id]"]', visible: false).value).to eq("1")
    expect(page.evaluate_script("window.searchableSelectFetchCalls")).to eq(0)
  end

  it "blocks submission when text has no matching selection" do
    find('[role="combobox"]').set("Unknown chemical")
    click_button "Adicionar produto"

    expect(page).to have_text("Selecione um item da lista.")
    expect(find('input[name="cart_chemical[chemical_id]"]', visible: false).value).to be_empty
  end

  it "passes additional search parameters to the database search" do
    CartChemical.create!(cart: carts(:three), chemical: chemicals(:one), quantity: 1)
    visit cart_path(carts(:three), entry: "1")
    find('[role="combobox"]').set("Vor")

    expect(page).to have_text("Nenhum resultado encontrado.")
    expect(page).not_to have_css('[role="option"]')
  end

  it "ignores results from an older remote search request" do
    page.execute_script(<<~JAVASCRIPT)
      window.searchableSelectRequests = [];
      window.fetch = (url) => new Promise((resolve) => {
        window.searchableSelectRequests.push({ url: url.toString(), resolve });
      });
    JAVASCRIPT

    field = find('[role="combobox"]')
    field.set("Vo")
    wait_for_search_requests(1)
    field.set("Ze")
    wait_for_search_requests(2)

    page.execute_script(<<~JAVASCRIPT)
      const response = (items) => ({ ok: true, json: () => Promise.resolve(items) });
      window.searchableSelectRequests[1].resolve(response([{ id: 3, product_name: "Zeta" }]));
      window.searchableSelectRequests[0].resolve(response([{ id: 1, product_name: "Vorax" }]));
    JAVASCRIPT

    expect(page).to have_css('[role="option"]', text: "Zeta")
    expect(page).not_to have_css('[role="option"]', text: "Vorax")
  end

  private

  def wait_for_search_requests(count)
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep(0.01) until page.evaluate_script("window.searchableSelectRequests?.length || 0") >= count
    end
  end
end
