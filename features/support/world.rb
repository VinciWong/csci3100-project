require "factory_bot"

World(FactoryBot::Syntax::Methods)

module LostAndFoundWorld
  def facility_named(name)
    Facility.find_by!(name: name)
  end

  def user_named(name)
    User.find_by!(name: name)
  end

  def item_titled(title)
    Item.find_by!(title: title)
  end
end

World(LostAndFoundWorld)
