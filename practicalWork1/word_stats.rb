# Метод для правильного склонения слова "слово" (1 слово, 2 слова, 5 слів)
def pluralize_words(count)
  rem100 = count % 100
  rem10 = count % 10

  if rem100.between?(11, 14)
    "#{count} слів"
  elsif rem10 == 1
    "#{count} слово"
  elsif rem10.between?(2, 4)
    "#{count} слова"
  else
    "#{count} слів"
  end
end

# Основной метод подсчета статистики
def word_stats(text)
  # Извлекаем только слова (игнорируем знаки препинания, сохраняем дефисы и апострофы)
  words = text.scan(/[[:alpha:]'-]+/)

  return "0 слів, найдовше: немає, унікальних: 0" if words.empty?

  # 1. Общее количество слов
  total_words = words.length

  # 2. Самое длинное слово
  longest_word = words.max_by(&:length)

  # 3. Количество уникальных слов (без учета регистра)
  unique_words = words.map(&:downcase).uniq.length

  "#{pluralize_words(total_words)}, найдовше: #{longest_word}, унікальних: #{unique_words}"
end

# --- Запуск программы ---
print "Введіть рядок тексту: "
user_input = gets.chomp

puts word_stats(user_input)