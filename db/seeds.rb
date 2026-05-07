if User.count.zero?
  User.create!(
    email: ENV.fetch("ADMIN_EMAIL", "admin@webstats.local"),
    password: ENV.fetch("ADMIN_PASSWORD", "password123")
  )
  puts "Admin user created: #{ENV.fetch('ADMIN_EMAIL', 'admin@webstats.local')}"
end
