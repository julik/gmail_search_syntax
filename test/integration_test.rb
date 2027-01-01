require "test_helper"
require "sqlite3"
require "yaml"

class IntegrationTest < Minitest::Test
  include GmailMessageIdHelper

  def setup
    @db = SQLite3::Database.new(":memory:")
    create_tables
    seed_labels
    seed_messages
  end

  def teardown
    @db&.close
  end

  def debug(message)
    puts message if ENV["DEBUG"]
  end

  def create_tables
    @db.execute_batch <<-SQL
      CREATE TABLE messages (
          id TEXT PRIMARY KEY,
          rfc822_message_id TEXT,
          subject TEXT,
          body TEXT,
          internal_date DATETIME,
          size_bytes INTEGER,
          
          is_important INTEGER DEFAULT 0,
          is_starred INTEGER DEFAULT 0,
          is_unread INTEGER DEFAULT 0,
          is_read INTEGER DEFAULT 0,
          is_muted INTEGER DEFAULT 0,
          
          in_inbox INTEGER DEFAULT 1,
          in_archive INTEGER DEFAULT 0,
          in_snoozed INTEGER DEFAULT 0,
          in_spam INTEGER DEFAULT 0,
          in_trash INTEGER DEFAULT 0,
          
          has_attachment INTEGER DEFAULT 0,
          has_youtube INTEGER DEFAULT 0,
          has_drive INTEGER DEFAULT 0,
          has_document INTEGER DEFAULT 0,
          has_spreadsheet INTEGER DEFAULT 0,
          has_presentation INTEGER DEFAULT 0,
          
          has_yellow_star INTEGER DEFAULT 0,
          has_orange_star INTEGER DEFAULT 0,
          has_red_star INTEGER DEFAULT 0,
          has_purple_star INTEGER DEFAULT 0,
          has_blue_star INTEGER DEFAULT 0,
          has_green_star INTEGER DEFAULT 0,
          has_red_bang INTEGER DEFAULT 0,
          has_orange_guillemet INTEGER DEFAULT 0,
          has_yellow_bang INTEGER DEFAULT 0,
          has_green_check INTEGER DEFAULT 0,
          has_blue_info INTEGER DEFAULT 0,
          has_purple_question INTEGER DEFAULT 0,
          
          category TEXT,
          mailing_list TEXT,
          
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE INDEX idx_messages_internal_date ON messages(internal_date);
      CREATE INDEX idx_messages_size_bytes ON messages(size_bytes);
      CREATE INDEX idx_messages_rfc822_message_id ON messages(rfc822_message_id);
      CREATE INDEX idx_messages_category ON messages(category);
      CREATE INDEX idx_messages_mailing_list ON messages(mailing_list);

      CREATE TABLE message_addresses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          message_id TEXT NOT NULL,
          address_type TEXT NOT NULL,
          email_address TEXT NOT NULL,
          display_name TEXT,
          
          FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE
      );

      CREATE INDEX idx_message_addresses_message_id ON message_addresses(message_id);
      CREATE INDEX idx_message_addresses_email ON message_addresses(email_address);
      CREATE INDEX idx_message_addresses_type_email ON message_addresses(address_type, email_address);

      CREATE TABLE labels (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL UNIQUE,
          is_system_label INTEGER DEFAULT 0,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP
      );

      CREATE INDEX idx_labels_name ON labels(name);

      CREATE TABLE message_labels (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          message_id TEXT NOT NULL,
          label_id TEXT NOT NULL,
          
          FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE,
          FOREIGN KEY (label_id) REFERENCES labels(id) ON DELETE CASCADE,
          UNIQUE(message_id, label_id)
      );

      CREATE INDEX idx_message_labels_message_id ON message_labels(message_id);
      CREATE INDEX idx_message_labels_label_id ON message_labels(label_id);
      CREATE INDEX idx_message_labels_both ON message_labels(message_id, label_id);

      CREATE TABLE attachments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          message_id TEXT NOT NULL,
          filename TEXT NOT NULL,
          content_type TEXT,
          size_bytes INTEGER,
          
          FOREIGN KEY (message_id) REFERENCES messages(id) ON DELETE CASCADE
      );

      CREATE INDEX idx_attachments_message_id ON attachments(message_id);
      CREATE INDEX idx_attachments_filename ON attachments(filename);
    SQL
  end

  def seed_labels
    labels_yaml = <<~YAML
      ---
      - id: CHAT
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: CHAT
        type: system
      - id: SENT
        name: SENT
        type: system
      - id: INBOX
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: INBOX
        type: system
      - id: IMPORTANT
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: IMPORTANT
        type: system
      - id: TRASH
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: TRASH
        type: system
      - id: DRAFT
        name: DRAFT
        type: system
      - id: SPAM
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: SPAM
        type: system
      - id: CATEGORY_FORUMS
        name: CATEGORY_FORUMS
        type: system
      - id: CATEGORY_UPDATES
        name: CATEGORY_UPDATES
        type: system
      - id: CATEGORY_PERSONAL
        name: CATEGORY_PERSONAL
        type: system
      - id: CATEGORY_PROMOTIONS
        name: CATEGORY_PROMOTIONS
        type: system
      - id: CATEGORY_SOCIAL
        name: CATEGORY_SOCIAL
        type: system
      - id: STARRED
        name: STARRED
        type: system
      - id: UNREAD
        name: UNREAD
        type: system
      - color:
          background_color: "#c9daf8"
          text_color: "#285bac"
        id: Label_10
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: "📥 Next Brief"
        type: user
      - color:
          background_color: "#ffe6c7"
          text_color: "#a46a21"
        id: Label_11
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: "✉️ All Briefs"
        type: user
      - id: Label_12
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora
        type: user
      - id: Label_13
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Other
        type: user
      - id: Label_14
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Newsletter
        type: user
      - id: Label_15
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Action
        type: user
      - id: Label_16
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Promotion
        type: user
      - id: Label_17
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Every (Every.To)
        type: user
      - id: Label_18
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Important Info
        type: user
      - id: Label_19
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Cora/Google Drive
        type: user
      - id: Label_2
        name: Apple Mail To Do
        type: user
      - id: Label_4
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Drafts (gmail)
        type: user
      - id: Label_5
        label_list_visibility: labelShow
        message_list_visibility: hide
        name: Junk (gmail)
        type: user
      - id: Label_6
        name: Notes
        type: user
      - id: Label_8
        name: Sent Messages (gmail)
        type: user
      - id: Label_9
        name: ror
        type: user
    YAML

    labels = YAML.load(labels_yaml)

    labels.each do |label|
      is_system = (label["type"] == "system") ? 1 : 0
      @db.execute(
        "INSERT INTO labels (id, name, is_system_label) VALUES (?, ?, ?)",
        [label["id"], label["name"], is_system]
      )
    end
  end

  def seed_messages
    senders = [
      "alice@example.com", "bob@example.com", "charlie@example.com",
      "david@company.com", "eve@startup.io", "frank@business.net",
      "grace@tech.com", "heidi@design.co", "ivan@marketing.com",
      "judy@sales.com"
    ]

    recipients = [
      "me@example.com", "team@example.com", "support@example.com",
      "info@example.com", "admin@example.com"
    ]

    subjects = [
      "Meeting tomorrow", "Quarterly report", "Project update",
      "Quick question", "Follow up", "Important announcement",
      "Weekly newsletter", "Invitation to event", "Budget proposal",
      "Code review needed"
    ]

    categories = ["primary", "social", "promotions", "updates", "forums", nil]

    mailing_lists = [
      "announcements@example.com", "dev-team@company.com",
      "newsletter@startup.io", nil, nil, nil
    ]

    attachment_names = [
      "report.pdf", "presentation.pptx", "spreadsheet.xlsx",
      "document.docx", "image.jpg", "archive.zip"
    ]

    label_ids = @db.execute("SELECT id FROM labels WHERE is_system_label = 0").flatten

    two_years_ago = Time.now - (2 * 365 * 24 * 60 * 60)
    now = Time.now

    100.times do |i|
      internal_date = Time.at(rand(two_years_ago.to_i..now.to_i))

      # Generate Gmail-style message ID based on timestamp
      # https://www.metaspike.com/dates-gmail-message-id-thread-id-timestamps/
      message_id = generate_gmail_message_id(internal_date)
      rfc822_id = "#{rand(1000000)}@example.com"

      subject = subjects.sample + " ##{i}"
      body = "This is the body of message #{i}. " + ("Lorem ipsum dolor sit amet. " * 10)

      size_bytes = rand(1024..10485760)

      category = categories.sample
      mailing_list = mailing_lists.sample

      @db.execute(
        <<-SQL,
        INSERT INTO messages (
          id, rfc822_message_id, subject, body, internal_date, size_bytes,
          is_important, is_starred, is_unread, is_read, is_muted,
          in_inbox, in_archive, in_snoozed, in_spam, in_trash,
          has_attachment, has_youtube, has_drive, has_document, has_spreadsheet, has_presentation,
          has_yellow_star, has_orange_star, has_red_star, has_purple_star, has_blue_star, has_green_star,
          has_red_bang, has_orange_guillemet, has_yellow_bang, has_green_check, has_blue_info, has_purple_question,
          category, mailing_list
        ) VALUES (
          ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?, ?,
          ?, ?
        )
        SQL
        [message_id, rfc822_id, subject, body,
          internal_date.strftime("%Y-%m-%d %H:%M:%S"), size_bytes,
          rand(2), rand(2), rand(2), rand(2), rand(2),
          rand(2), rand(2), rand(2), rand(2), rand(2),
          rand(2), rand(2), rand(2), rand(2), rand(2), rand(2),
          rand(2), rand(2), rand(2), rand(2), rand(2), rand(2),
          rand(2), rand(2), rand(2), rand(2), rand(2),
          category, mailing_list]
      )

      sender = senders.sample
      @db.execute(
        "INSERT INTO message_addresses (message_id, address_type, email_address) VALUES (?, ?, ?)",
        [message_id, "from", sender]
      )

      rand(1..3).times do
        recipient = recipients.sample
        address_type = ["to", "cc"].sample
        @db.execute(
          "INSERT INTO message_addresses (message_id, address_type, email_address) VALUES (?, ?, ?)",
          [message_id, address_type, recipient]
        )
      end

      rand(0..3).times do
        label_id = label_ids.sample
        begin
          @db.execute(
            "INSERT INTO message_labels (message_id, label_id) VALUES (?, ?)",
            [message_id, label_id]
          )
        rescue SQLite3::ConstraintException
        end
      end

      if rand < 0.3
        rand(1..2).times do
          filename = attachment_names.sample
          @db.execute(
            "INSERT INTO attachments (message_id, filename, content_type, size_bytes) VALUES (?, ?, ?, ?)",
            [message_id, filename, "application/octet-stream", rand(1024..5242880)]
          )
        end
      end
    end
  end

  def test_database_setup_successful
    message_count = @db.get_first_value("SELECT COUNT(*) FROM messages")
    assert_equal 100, message_count

    label_count = @db.get_first_value("SELECT COUNT(*) FROM labels")
    assert_equal 30, label_count

    address_count = @db.get_first_value("SELECT COUNT(*) FROM message_addresses")
    assert message_count > 0

    debug "\nDatabase seeded successfully:"
    debug "  Messages: #{message_count}"
    debug "  Labels: #{label_count}"
    debug "  Addresses: #{address_count}"
    debug "  Attachments: #{@db.get_first_value("SELECT COUNT(*) FROM attachments")}"
    debug "  Message-Label associations: #{@db.get_first_value("SELECT COUNT(*) FROM message_labels")}"
  end

  def test_query_5_latest_messages
    rows = @db.execute(<<-SQL)
      SELECT m.id, m.subject, m.internal_date
      FROM messages m
      ORDER BY m.internal_date DESC
      LIMIT 5
    SQL

    assert_equal 5, rows.length

    debug "\n5 Latest messages:"
    rows.each do |row|
      debug "  #{row[0]}: #{row[1]} (#{row[2]})"
    end

    dates = rows.map { |r| r[2] }
    assert_equal dates.sort.reverse, dates, "Messages should be ordered by date DESC"
  end

  def test_query_with_from_operator
    ast = GmailSearchSyntax.parse!("from:alice@example.com")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    assert rows.length > 0, "Should find messages from alice@example.com"

    rows.each do |row|
      message_id = row[0]
      addresses = @db.execute(
        "SELECT email_address FROM message_addresses WHERE message_id = ? AND address_type = 'from'",
        [message_id]
      )
      assert addresses.any? { |addr| addr[0] == "alice@example.com" },
        "Message #{message_id} should have alice@example.com as sender"
    end

    debug "\nFound #{rows.length} messages from alice@example.com"
  end

  def test_query_with_subject_operator
    ast = GmailSearchSyntax.parse!("subject:meeting")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    assert rows.length > 0, "Should find messages with 'meeting' in subject"

    rows.each do |row|
      message_id = row[0]
      subject = @db.get_first_value("SELECT subject FROM messages WHERE id = ?", [message_id])
      assert subject.downcase.include?("meeting"),
        "Message #{message_id} subject '#{subject}' should contain 'meeting'"
    end

    debug "\nFound #{rows.length} messages with 'meeting' in subject"
  end

  def test_query_with_has_attachment
    ast = GmailSearchSyntax.parse!("has:attachment")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    assert rows.length > 0, "Should find messages with attachments"

    rows.each do |row|
      message_id = row[0]
      has_attachment = @db.get_first_value(
        "SELECT has_attachment FROM messages WHERE id = ?",
        [message_id]
      )
      assert_equal 1, has_attachment, "Message #{message_id} should have has_attachment = 1"
    end

    debug "\nFound #{rows.length} messages with attachments"
  end

  def test_query_with_complex_conditions
    ast = GmailSearchSyntax.parse!("from:alice@example.com subject:meeting")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    rows.each do |row|
      message_id = row[0]

      addresses = @db.execute(
        "SELECT email_address FROM message_addresses WHERE message_id = ? AND address_type = 'from'",
        [message_id]
      )
      assert addresses.any? { |addr| addr[0] == "alice@example.com" },
        "Message #{message_id} should be from alice@example.com"

      subject = @db.get_first_value("SELECT subject FROM messages WHERE id = ?", [message_id])
      assert subject.downcase.include?("meeting"),
        "Message #{message_id} subject '#{subject}' should contain 'meeting'"
    end

    debug "\nFound #{rows.length} messages from alice@example.com with 'meeting' in subject"
  end

  def test_query_with_label
    label_name = "Cora"

    label_exists = @db.get_first_value("SELECT COUNT(*) FROM labels WHERE name = ?", [label_name])
    assert label_exists > 0, "Label '#{label_name}' should exist"

    ast = GmailSearchSyntax.parse!("label:Cora")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    rows.each do |row|
      message_id = row[0]

      labels = @db.execute(
        "SELECT l.name FROM message_labels ml " \
        "INNER JOIN labels l ON ml.label_id = l.id " \
        "WHERE ml.message_id = ?",
        [message_id]
      )
      label_names = labels.map { |l| l[0] }
      assert label_names.include?("Cora"),
        "Message #{message_id} should have label 'Cora', has: #{label_names.inspect}"
    end

    debug "\nFound #{rows.length} messages with label 'Cora'"
  end

  def test_query_with_date_range
    one_year_ago = (Time.now - 365 * 24 * 60 * 60).strftime("%Y/%m/%d")
    one_year_ago_time = Time.parse(one_year_ago)

    ast = GmailSearchSyntax.parse!("after:#{one_year_ago}")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    assert rows.length > 0, "Should find messages from the last year"

    rows.each do |row|
      message_id = row[0]
      internal_date_str = @db.get_first_value(
        "SELECT internal_date FROM messages WHERE id = ?",
        [message_id]
      )
      internal_date = Time.parse(internal_date_str)
      assert internal_date > one_year_ago_time,
        "Message #{message_id} date #{internal_date} should be after #{one_year_ago_time}"
    end

    debug "\nFound #{rows.length} messages after #{one_year_ago}"
  end

  def test_query_with_size_filter
    ast = GmailSearchSyntax.parse!("larger:1M")
    visitor = GmailSearchSyntax::SqlVisitor.new
    visitor.visit(ast)

    sql, params = visitor.to_query.to_sql

    rows = @db.execute(sql, params)

    rows.each do |row|
      message_id = row[0]
      size = @db.get_first_value("SELECT size_bytes FROM messages WHERE id = ?", [message_id])
      assert size > 1048576, "Message #{message_id} should be larger than 1M"
    end

    debug "\nFound #{rows.length} messages larger than 1M"
  end

  def test_gmail_message_ids_encode_timestamps
    # Test that our generated message IDs follow Gmail's pattern
    # Reference: https://www.metaspike.com/dates-gmail-message-id-thread-id-timestamps/

    rows = @db.execute("SELECT id, internal_date FROM messages LIMIT 5")

    rows.each do |message_id, internal_date_str|
      internal_date = Time.parse(internal_date_str)

      # Gmail message IDs should be 15-16 hex digits
      assert message_id.match?(/^[0-9a-f]{15,16}$/), "Message ID should be 15-16 hex digits: #{message_id}"

      # Decode the timestamp from the message ID (drop last 5 digits, convert from hex)
      timestamp_hex = message_id[0..-6] # Drop last 5 digits
      decoded_timestamp_ms = timestamp_hex.to_i(16)
      decoded_time = Time.at(decoded_timestamp_ms / 1000.0)

      # The decoded timestamp should be very close to the internal_date
      # Allow a small margin of error due to timing
      time_diff = (decoded_time - internal_date).abs
      assert time_diff < 1, "Decoded timestamp should match internal_date within 1 second. " \
                            "Message ID: #{message_id}, Internal: #{internal_date}, Decoded: #{decoded_time}, Diff: #{time_diff}s"

      debug "\nMessage ID #{message_id} decodes to #{decoded_time} (internal_date: #{internal_date})"
    end
  end

  def test_gmail_message_id_with_seeded_random
    # Test that the random: parameter allows reproducible message IDs
    test_time = Time.parse("2024-06-15 12:00:00 UTC")

    # Generate two IDs with the same seed - should be identical
    seeded_random1 = Random.new(12345)
    id1 = generate_gmail_message_id(test_time, random: seeded_random1)

    seeded_random2 = Random.new(12345)
    id2 = generate_gmail_message_id(test_time, random: seeded_random2)

    assert_equal id1, id2, "Same seed should produce same message ID"

    # Generate two IDs with different seeds - should be different
    seeded_random3 = Random.new(11111)
    seeded_random4 = Random.new(22222)
    id3 = generate_gmail_message_id(test_time, random: seeded_random3)
    id4 = generate_gmail_message_id(test_time, random: seeded_random4)

    refute_equal id3, id4, "Different seeds should produce different message IDs"

    # All should decode to the same timestamp
    [id1, id2, id3, id4].each do |msg_id|
      timestamp_hex = msg_id[0..-6]
      decoded_timestamp_ms = timestamp_hex.to_i(16)
      decoded_time = Time.at(decoded_timestamp_ms / 1000.0)

      time_diff = (decoded_time - test_time).abs
      assert time_diff < 1, "All IDs should decode to the same timestamp"
    end

    debug "\nSeeded ID 1: #{id1}"
    debug "Seeded ID 2: #{id2}"
    debug "Seeded ID 3: #{id3}"
    debug "Seeded ID 4: #{id4}"
  end

  # The Postgres SQL differs only for older_than: and newer_than:, so SQLite can run the rest of it too
  VISITORS = [GmailSearchSyntax::SQLiteVisitor, GmailSearchSyntax::PostgresVisitor]

  # Replaces the random messages with known ones, the subject of each is also its ID
  def replace_messages(messages)
    @db.execute("DELETE FROM messages")
    messages.each do |id, attributes|
      columns = {body: "text", internal_date: "2024-01-01 10:00:00"}.merge(attributes.except(:addresses, :labels, :files), id: id, subject: id)
      @db.execute("INSERT INTO messages (#{columns.keys.join(", ")}) VALUES (#{columns.map { "?" }.join(", ")})", columns.values)
      attributes.fetch(:addresses, {}).each do |type, address|
        @db.execute("INSERT INTO message_addresses (message_id, address_type, email_address) VALUES (?, ?, ?)", [id, type.to_s, address])
      end
      attributes.fetch(:labels, []).each do |name|
        @db.execute("INSERT INTO message_labels (message_id, label_id) SELECT ?, id FROM labels WHERE name = ?", [id, name])
      end
      attributes.fetch(:files, []).each do |filename|
        @db.execute("INSERT INTO attachments (message_id, filename) VALUES (?, ?)", [id, filename])
      end
    end
  end

  def assert_finds(expected_ids, query)
    VISITORS.each do |visitor_class|
      visitor = visitor_class.new(current_user_email: "me@example.com")
      visitor.visit(GmailSearchSyntax.parse!(query))
      sql, params = visitor.to_query.to_sql
      assert_equal expected_ids.sort, @db.execute(sql, params).flatten.sort, "#{query} with #{visitor_class}: #{sql}"
    end
  end

  def test_in_anywhere_does_not_limit_the_results
    replace_messages("movie" => {in_trash: 1, in_inbox: 0}, "dinner" => {})

    assert_finds %w[movie dinner], "in:anywhere"
    assert_finds %w[movie], "in:anywhere movie"
    assert_finds %w[movie], "movie in:anywhere"
    assert_finds %w[movie dinner], "in:anywhere OR movie"
    assert_finds [], "-in:anywhere"
  end

  def test_operators_with_numbers_for_values
    replace_messages("5" => {addresses: {from: "5"}, labels: ["Cora"], files: ["5.pdf"], mailing_list: "5", category: "5"}, "other" => {})

    %w[from:5 subject:5 filename:5 list:5 category:5].each { |query| assert_finds %w[5], query }
    %w[label:5 to:5 rfc822msgid:5 before:5 older:5].each { |query| assert_finds [], query }
    assert_finds %w[5 other], "after:2023"
  end

  def test_terms_with_nothing_to_search_for_are_ignored
    replace_messages("movie" => {}, "dinner" => {})

    GmailSearchSyntax::Parser::OPERATORS.each do |name|
      assert_finds %w[movie dinner], "#{name}:"
      assert_finds %w[movie dinner], "-#{name}:"
      assert_finds %w[movie], "movie #{name}:"
      assert_finds %w[movie], "movie OR #{name}:()"
      assert_finds %w[movie dinner], "#{name}:{}"
    end
    assert_finds %w[movie dinner], "()"
    assert_finds %w[movie], "() movie"
  end

  def test_grouped_values_apply_to_the_operator
    replace_messages(
      "ann" => {addresses: {from: "ann@example.com"}, labels: ["Cora"]},
      "bob" => {addresses: {from: "bob@example.com"}, labels: ["Notes"]},
      "eve" => {addresses: {from: "eve@example.com"}, body: "ann@example.com"},
      "me" => {addresses: {from: "me@example.com"}, body: "ann bob"}
    )

    assert_finds %w[ann bob], "from:(ann@example.com OR bob@example.com)"
    assert_finds %w[ann bob], "from:{ann@ bob@}"
    assert_finds %w[me eve], "from:(me OR eve@)"
    assert_finds %w[ann], "subject:(ann OR nobody)"
    assert_finds [], "subject:(ann bob)"
    assert_finds %w[bob eve me], "subject:( -ann)"
    assert_finds %w[ann], "has:{drive youtube} OR subject:(ann)"
  end

  def test_several_labels_in_one_query
    replace_messages("both" => {labels: %w[Cora Notes]}, "one" => {labels: %w[Cora]}, "none" => {})

    assert_finds %w[both], "label:Cora label:Notes"
    assert_finds %w[both one], "label:{Cora Notes}"
    assert_finds %w[both], "has:userlabels label:Notes"
  end

  def test_negation_looks_at_all_rows_of_the_message
    replace_messages(
      "cora" => {labels: %w[Cora], addresses: {from: "ann@example.com"}, files: %w[a.pdf], category: "primary"},
      "both" => {labels: %w[Cora Notes], addresses: {from: "ann@example.com", to: "bob@example.com"}, files: %w[a.pdf b.txt]},
      "notes" => {labels: %w[Notes], addresses: {from: "bob@example.com"}, files: %w[b.txt], category: "social"},
      "bare" => {body: nil}
    )

    assert_finds %w[notes bare], "-label:Cora"
    assert_finds %w[notes], "label:Notes -label:Cora"
    assert_finds %w[bare], "-(label:Cora OR label:Notes)"
    assert_finds %w[cora notes bare], "-(label:Cora label:Notes)"
    assert_finds %w[notes bare], "-from:ann@example.com"
    assert_finds %w[notes bare], "-filename:pdf"
    assert_finds %w[cora both], "-( -label:Cora)"
    # NULL columns
    assert_finds %w[both notes bare], "-category:primary"
    assert_finds %w[cora both bare], "-notes"
  end

  def test_around_with_the_implementation_from_the_documentation
    example = File.read(File.expand_path("../GMAIL_BEHAVIOR.md", __dir__))[/```ruby\n(.*?)```/m, 1]
    eval(example.sub("db.", "@db.")) # standard:disable Security/Eval
    visitor_class = self.class.const_get(:MyVisitor)
    replace_messages("near" => {body: "Red one two blue"}, "far" => {body: "blue one two three four red"}, "one" => {body: "red"})
    find = ->(query) do
      visitor = visitor_class.new
      visitor.visit(GmailSearchSyntax.parse!(query))
      @db.execute(*visitor.to_query.to_sql).flatten.sort
    end

    assert_equal %w[near], find.call("red AROUND 2 blue")
    assert_equal %w[near], find.call("blue AROUND 2 red")
    assert_equal [], find.call("red AROUND 1 blue")
    assert_equal %w[far near], find.call("red AROUND 4 blue")
    assert_equal %w[far one], find.call("-(red AROUND 2 blue)")
    assert_equal %w[far near], find.call("three OR red AROUND 2 blue")
    assert_raises(GmailSearchSyntax::UnsupportedOperatorError) { find.call("red AROUND 3 blue AROUND 3 green") }
  end

  # These are the results from a real Gmail account, see GMAIL_BEHAVIOR.md
  def test_finds_what_gmail_finds
    me = {from: "me@example.com", to: "me@example.com"}
    @db.execute("INSERT OR IGNORE INTO labels (id, name, is_system_label) VALUES ('SENT', 'SENT', 1)")
    replace_messages(
      "A" => {body: "apple banana", labels: %w[SENT Cora], addresses: me, in_inbox: 0},
      "B" => {body: "apple", labels: %w[SENT Cora Notes], addresses: me, in_inbox: 0},
      "C" => {body: "banana", labels: %w[SENT Notes], addresses: me, in_inbox: 0},
      "D" => {body: "call 0612345678", labels: %w[SENT], addresses: me},
      "E" => {body: "call 612345678", labels: %w[SENT], addresses: me},
      "F" => {body: "meet at 10:30", labels: %w[SENT], addresses: me},
      "G" => {body: "room 30 seats 10", labels: %w[SENT], addresses: me},
      "H" => {body: "red one two blue one two green", labels: %w[SENT], addresses: me.merge(cc: "me+cc@example.com")}
    )
    all = %w[A B C D E F G H]

    assert_finds %w[A], "apple - banana"
    assert_finds %w[C], "(-apple banana)"
    assert_finds %w[A C D E F G H], "{-apple banana}"
    assert_finds %w[A B], "(apple OR)"
    assert_finds %w[D], "0612345678"
    assert_finds %w[F], "10:30"
    assert_finds %w[C D E F G H], "-label:Cora"
    assert_finds %w[B], "label:Cora label:Notes"
    assert_finds %w[A B H], "(label:Cora OR green)"
    assert_finds [], "from:me+cc@example.com"
    assert_finds %w[H], "cc:me+cc@example.com"
    assert_finds %w[D E F G H], "in:INBOX"
    assert_finds all, "in:sent"
    assert_finds %w[A B], "in:anywhere apple"
    assert_finds all, "from:"
  end

  def test_from_looks_at_the_sender_only
    replace_messages(
      "sender" => {addresses: {from: "ann@example.com", to: "bob@example.com"}},
      "cc" => {addresses: {from: "bob@example.com", cc: "ann@example.com"}},
      "bcc" => {addresses: {from: "bob@example.com", bcc: "ann@example.com"}}
    )

    assert_finds %w[sender], "from:ann@example.com"
    assert_finds %w[cc bcc], "-from:ann@example.com"
    assert_finds %w[cc bcc], "to:ann@example.com"
  end

  def test_or_finds_messages_with_rows_for_one_side_only
    replace_messages("label" => {labels: %w[Cora]}, "file" => {files: %w[a.pdf]}, "from" => {addresses: {from: "ann@"}}, "word" => {}, "other" => {})

    assert_finds %w[label word], "label:Cora OR word"
    assert_finds %w[label file from word], "{label:Cora filename:pdf from:ann@ subject:word}"
    assert_finds %w[label], "label:Cora (word OR has:userlabels)"
    assert_finds %w[file from other], "-{label:Cora word}"
  end

  def test_in_is_and_has_do_not_care_about_case
    replace_messages("match" => {in_inbox: 1, is_starred: 1, has_drive: 1, has_red_bang: 1}, "other" => {in_inbox: 0})

    %w[in:INBOX in:Inbox is:Starred has:DRIVE has:Red-Bang].each { |query| assert_finds %w[match], query }
  end

  def test_in_sent_and_in_drafts_use_the_system_labels
    replace_messages("sent" => {labels: %w[SENT]}, "draft" => {labels: %w[DRAFT]}, "other" => {labels: %w[Cora]})

    assert_finds %w[sent], "in:sent"
    assert_finds %w[draft], "in:drafts"
    assert_finds %w[draft], "in:draft"
    assert_finds %w[draft other], "-in:sent"
  end

  def test_dates_in_every_notation
    replace_messages("old" => {internal_date: "2003-12-31 10:00:00"}, "new" => {internal_date: "2004-10-01 10:00:00"})

    %w[2004/04/16 04/16/2004 2004/4/16 4/16/2004 2004-04-16].each do |date|
      assert_finds %w[new], "after:#{date}"
      assert_finds %w[old], "before:#{date}"
    end
    assert_finds %w[new], "after:2004/9/5"
  end

  def test_several_filenames_in_one_query
    replace_messages("both" => {files: %w[a.pdf b.txt]}, "one" => {files: %w[a.pdf]})

    assert_finds %w[both], "filename:pdf filename:b.txt"
    assert_finds %w[both one], "filename:(pdf OR txt)"
  end
end
