module OrderSystem
  # 2. Система знижок (три Lambda, які повертають нову суму без зміни оригіналу)
  DISCOUNT_OVER_1000 = ->(order) do
    order[:amount] > 1000 ? (order[:amount] * 0.90).round(2) : order[:amount]
  end

  DISCOUNT_BOOKS = ->(order) do
    order[:category] == :books ? (order[:amount] * 0.95).round(2) : order[:amount]
  end

  DISCOUNT_ELECTRONICS = ->(order) do
    order[:category] == :electronics ? (order[:amount] * 0.85).round(2) : order[:amount]
  end

  module_function

  # 1. Фільтрація: приймає блок з умовою фільтрації та повертає новий масив замовлень
  def filter_orders(orders, &block)
    return orders.dup unless block_given?

    orders.select(&block)
  end

  # 2. Застосування знижки: приймає Lambda-правило та повертає оновлену копію замовлення
  def apply_discount(order, rule)
    raise ArgumentError, 'Правило знижки має бути об’єктом Proc/Lambda' unless rule.respond_to?(:call)

    new_amount = rule.call(order)
    order.merge(amount: new_amount)
  end

  # 3. Обробка замовлень: приймає Proc та застосовує операцію до кожного замовлення
  def process_orders(orders, operation)
    raise ArgumentError, 'Операція має бути об’єктом Proc' unless operation.is_a?(Proc)

    orders.map { |order| operation.call(order) }
  end

  # 4. Статистика: використовує select, map та reduce без мутації вхідного масиву
  def calculate_stats(orders)
    total_count = orders.size
    paid_orders = orders.select { |o| o[:status] == :paid }
    paid_count = paid_orders.size

    paid_amounts = paid_orders.map { |o| o[:amount] }
    total_paid_amount = paid_amounts.reduce(0.0) { |sum, amount| sum + amount }.round(2)
    average_paid_amount = paid_count.positive? ? (total_paid_amount / paid_count).round(2) : 0.0

    {
      total_orders: total_count,
      paid_orders: paid_count,
      total_paid_amount: total_paid_amount,
      average_paid_amount: average_paid_amount
    }
  end
end

# --- Демонстрація роботи системи ---

# Заморожуємо початкові дані, щоб гарантувати їх незмінність (immutability)
ORDERS = [
  { id: 1, customer: 'Олена Коваленко', amount: 1500.0, status: :paid,      category: :electronics },
  { id: 2, customer: 'Іван Петренко',   amount: 450.0,  status: :paid,      category: :books },
  { id: 3, customer: 'Марія Сидоренко', amount: 800.0,  status: :pending,   category: :clothing },
  { id: 4, customer: 'Олег Бондаренко', amount: 2200.0, status: :paid,      category: :clothing },
  { id: 5, customer: 'Анна Мельник',    amount: 320.0,  status: :cancelled, category: :books },
  { id: 6, customer: 'Дмитро Ткаченко', amount: 1200.0, status: :paid,      category: :electronics }
].map(&:freeze).freeze

# Proc для форматування опису замовлення
format_order_proc = Proc.new do |order|
  format(
    'Замовлення #%<id>d | Клієнт: %<customer>-16s | Категорія: %<category>-11s | Статус: %<status>-9s | Сума: %<amount>.2f грн',
    order
  )
end

# Proc для виведення інформації в консоль
print_order_proc = Proc.new do |order|
  puts format_order_proc.call(order)
end

puts '=== 1. Усі початкові замовлення (вивід через Proc) ==='
OrderSystem.process_orders(ORDERS, print_order_proc)

puts "\n=== 2. Фільтрація через Block (лише оплачені замовлення дорожчі за 1000 грн) ==="
expensive_paid = OrderSystem.filter_orders(ORDERS) do |order|
  order[:status] == :paid && order[:amount] > 1000
end
OrderSystem.process_orders(expensive_paid, print_order_proc)

puts "\n=== 3. Застосування знижок через Lambda (початкові дані не змінюються) ==="
discounted_electronics = OrderSystem.filter_orders(ORDERS) { |o| o[:category] == :electronics }
                                    .map { |o| OrderSystem.apply_discount(o, OrderSystem::DISCOUNT_ELECTRONICS) }
puts 'Електроніка зі знижкою 15%:'
OrderSystem.process_orders(discounted_electronics, print_order_proc)

discounted_books = OrderSystem.filter_orders(ORDERS) { |o| o[:category] == :books }
                              .map { |o| OrderSystem.apply_discount(o, OrderSystem::DISCOUNT_BOOKS) }
puts "\nКниги зі знижкою 5%:"
OrderSystem.process_orders(discounted_books, print_order_proc)

discounted_large = OrderSystem.filter_orders(ORDERS) { |o| o[:amount] > 1000 }
                              .map { |o| OrderSystem.apply_discount(o, OrderSystem::DISCOUNT_OVER_1000) }
puts "\nЗамовлення понад 1000 грн зі знижкою 10%:"
OrderSystem.process_orders(discounted_large, print_order_proc)

puts "\n=== 4. Статистика за замовленнями (select + map + reduce) ==="
stats = OrderSystem.calculate_stats(ORDERS)
puts "Усього замовлень:            #{stats[:total_orders]}"
puts "Оплачених замовлень:         #{stats[:paid_orders]}"
puts format('Загальна вартість оплачених: %.2f грн', stats[:total_paid_amount])
puts format('Середня вартість оплачених:  %.2f грн', stats[:average_paid_amount])