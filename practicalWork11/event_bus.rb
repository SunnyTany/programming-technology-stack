class EventBus
  Subscriber = Struct.new(:id, :handler, keyword_init: true)

  def initialize
    @subscribers = Hash.new { |hash, key| hash[key] = [] }
    @filters = Hash.new { |hash, key| hash[key] = [] }
    @middlewares = []
    @error_handlers = []
    @next_id = 0
    @history = [] # Журнал подій для розрахунку статистики через Enumerable
  end

  # 1. Реєстрація обробника події через Block; повертає унікальний ID підписника
  def subscribe(event, &block)
    raise ArgumentError, 'Необхідно передати блок обробника' unless block_given?

    id = generate_id
    @subscribers[event] << Subscriber.new(id: id, handler: block)
    id
  end

  # 1. Видалення обробника за назвою події та ID
  def unsubscribe(event, id)
    return false unless @subscribers.key?(event)

    before_size = @subscribers[event].size
    @subscribers[event].reject! { |sub| sub.id == id }
    @subscribers[event].size < before_size
  end

  # 2. Реєстрація middleware (Proc або Lambda) зі збереженням порядку виконання
  def use(middleware = nil, &block)
    fn = middleware || block
    raise ArgumentError, 'Middleware має бути Proc або Lambda' unless fn.respond_to?(:call)

    @middlewares << fn
    self
  end

  # 3. Реєстрація Lambda-фільтра для події
  def add_filter(event, predicate)
    raise ArgumentError, 'Фільтр має бути Lambda або Proc' unless predicate.respond_to?(:call)

    @filters[event] << predicate
    self
  end

  # 4. Реєстрація глобального обробника помилок підписників
  def on_error(&block)
    raise ArgumentError, 'Необхідно передати блок для on_error' unless block_given?

    @error_handlers << block
    self
  end

  # 1, 2, 3, 4. Публікація події з проходженням фільтрів, middleware та ізоляцією помилок
  def publish(event, payload = {})
    event_record = { event: event, rejected: false, success_count: 0, error_count: 0 }

    # Перевірка всіх фільтрів події (якщо хоча б один повертає false/nil — подія відхиляється)
    unless passes_filters?(event, payload)
      event_record[:rejected] = true
      @history << event_record
      return false
    end

    # Фінальний крок ланцюжка middleware: виклик усіх підписників у порядку реєстрації
    dispatch_to_subscribers = ->(processed_payload) do
      @subscribers[event].dup.each do |subscriber|
        subscriber.handler.call(processed_payload)
        event_record[:success_count] += 1
      rescue StandardError => e
        event_record[:error_count] += 1
        notify_error_handlers(event, e, subscriber.id)
      end
    end

    # Побудова ланцюжка middleware у прямому порядку реєстрації
    pipeline = @middlewares.reverse.reduce(dispatch_to_subscribers) do |next_handler, mw|
      ->(current_payload) { mw.call(current_payload, next_handler) }
    end

    pipeline.call(payload)
    @history << event_record
    true
  end

  # 5. Замикання (Closure): створює Lambda з внутрішнім лічильником публікацій
  def self.create_rate_limiter(limit)
    raise ArgumentError, 'Ліміт має бути невід’ємним цілим числом' unless limit.is_a?(Integer) && limit >= 0

    count = 0
    ->(_payload = nil) do
      if count < limit
        count += 1
        true
      else
        false
      end
    end
  end

  # 6. Статистика роботи шини на основі Enumerable
  def stats
    {
      published_events: @history.count { |item| !item[:rejected] },
      rejected_events: @history.count { |item| item[:rejected] },
      successful_handlers: @history.sum { |item| item[:success_count] },
      handler_errors: @history.sum { |item| item[:error_count] }
    }
  end

  private

  def generate_id
    @next_id += 1
  end

  def passes_filters?(event, payload)
    @filters[event].all? { |predicate| predicate.call(payload) }
  end

  def notify_error_handlers(event, error, subscriber_id)
    @error_handlers.each { |handler| handler.call(event, error, subscriber_id) }
  end
end

# --- Демонстрація роботи EventBus ---

bus = EventBus.new

# 4. Налаштовуємо обробник помилок
bus.on_error do |event, error, subscriber_id|
  puts "  [ERROR HANDLER] Подія '#{event}', підписник ##{subscriber_id}: #{error.class} — #{error.message}"
end

# 2. Додаємо два middleware (Proc та Lambda) у чіткому порядку
logger_middleware = Proc.new do |payload, next_handler|
  puts "  [MW 1: Logger] Отримано дані: #{payload.inspect}"
  next_handler.call(payload)
end

enrich_middleware = ->(payload, next_handler) do
  if payload[:blocked]
    puts '  [MW 2: Guard] Обробку зупинено middleware!'
    next
  end

  enriched = payload.merge(processed_at: '2026-12-26')
  puts '  [MW 2: Enrich] Додано мітку часу'
  next_handler.call(enriched)
end

bus.use(logger_middleware)
   .use(enrich_middleware)

# 3. Додаємо фільтр валідації суми та 5. Лімітер на 3 публікації через замикання
positive_amount_filter = ->(payload) { payload[:amount].to_i > 0 }
rate_limiter = EventBus.create_rate_limiter(3)

bus.add_filter(:order_created, positive_amount_filter)
   .add_filter(:order_created, rate_limiter)

# 1. Підписуємо обробники на подію :order_created
sub1_id = bus.subscribe(:order_created) do |data|
  puts "  [Sub ##{sub1_id}] Збереження замовлення ##{data[:id]} на суму #{data[:amount]} грн (#{data[:processed_at]})"
end

sub2_id = bus.subscribe(:order_created) do |data|
  raise 'Збій відправки email-повідомлення!' if data[:fail_email]

  puts "  [Sub ##{sub2_id}] Відправлено чек клієнту за замовленням ##{data[:id]}"
end

sub3_id = bus.subscribe(:order_created) do |data|
  puts "  [Sub ##{sub3_id}] Оновлено аналітику продажів для замовлення ##{data[:id]}"
end

puts '=== Тест 1: Успішна публікація ==='
bus.publish(:order_created, { id: 101, amount: 500 })

puts "\n=== Тест 2: Подія відхилена фільтром (сума <= 0) ==="
bus.publish(:order_created, { id: 102, amount: -50 })

puts "\n=== Тест 3: Помилка в одному з підписників (інші продовжують роботу) ==="
bus.publish(:order_created, { id: 103, amount: 1200, fail_email: true })

puts "\n=== Тест 4: Відписка першого обробника (unsubscribe) + третя дозволена публікація ==="
bus.unsubscribe(:order_created, sub1_id)
bus.publish(:order_created, { id: 104, amount: 750 })

puts "\n=== Тест 5: Спрацювання Rate Limiter (перевищено ліміт у 3 публікації) ==="
bus.publish(:order_created, { id: 105, amount: 300 })

puts "\n=== Підсумкова статистика EventBus ==="
stats = bus.stats
puts "Опубліковано подій:         #{stats[:published_events]}"
puts "Відхилено подій (фільтри):  #{stats[:rejected_events]}"
puts "Успішних викликів підписн.: #{stats[:successful_handlers]}"
puts "Помилок у підписниках:      #{stats[:handler_errors]}"