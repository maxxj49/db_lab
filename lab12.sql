USE library_lab;

-- ===== Task 1: session variables and SELECT INTO =====
SET @book_id = 1;
SET @title = NULL, @price = NULL, @stock = NULL;
SELECT title, price, stock INTO @title, @price, @stock
FROM books WHERE book_id = @book_id;
SELECT @book_id AS book_id, @title AS title, @price AS price, @stock AS stock;

-- ===== Task 2: procedure with a book ID =====
DROP PROCEDURE IF EXISTS e12_book_lookup;
DELIMITER //
CREATE PROCEDURE e12_book_lookup(IN p_book_id INT)
BEGIN
    DECLARE v_title VARCHAR(200);
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_stock INT;
    DECLARE v_found BOOLEAN DEFAULT TRUE;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = FALSE;

    SELECT title, price, stock INTO v_title, v_price, v_stock
    FROM books WHERE book_id = p_book_id;
    IF v_found THEN
        SELECT p_book_id AS book_id, v_title AS title,
               v_price AS price, v_stock AS stock;
    ELSE
        SELECT p_book_id AS book_id, 'Book not found' AS message;
    END IF;
END //
DELIMITER ;

CALL e12_book_lookup(1);     
CALL e12_book_lookup(999);   

-- ===== Task 3: cursor, count titles and add stock =====
DROP PROCEDURE IF EXISTS e12_stock_totals;
DELIMITER //
CREATE PROCEDURE e12_stock_totals()
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_stock INT;
    DECLARE n_titles INT DEFAULT 0;
    DECLARE total_copies INT DEFAULT 0;
    DECLARE cur CURSOR FOR SELECT stock FROM books ORDER BY book_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN cur;
    read_books: LOOP
        FETCH cur INTO v_stock;
        IF done THEN
            LEAVE read_books;
        END IF;
        SET n_titles = n_titles + 1;
        SET total_copies = total_copies + IFNULL(v_stock, 0);
    END LOOP;
    CLOSE cur;
    SELECT n_titles AS titles, total_copies AS copies;
END //
DELIMITER ;

CALL e12_stock_totals();                                  
SELECT COUNT(*) AS titles, SUM(stock) AS copies FROM books;  

-- ===== Task 5 (optional): guarded stock change =====
DROP PROCEDURE IF EXISTS e12_adjust_stock;
DELIMITER //
CREATE PROCEDURE e12_adjust_stock(IN p_book_id INT, IN p_delta INT)
BEGIN
    DECLARE v_changed INT;
    UPDATE books SET stock = stock + p_delta
    WHERE book_id = p_book_id AND stock + p_delta >= 0;
    SET v_changed = ROW_COUNT();
    SELECT p_book_id AS book_id, p_delta AS change_requested,
           v_changed AS rows_changed,
           (SELECT stock FROM books WHERE book_id = p_book_id) AS stock_now;
END //
DELIMITER ;

SELECT book_id, stock FROM books WHERE book_id = 1;   
START TRANSACTION;
CALL e12_adjust_stock(1, 3);     
CALL e12_adjust_stock(1, -20);    
ROLLBACK;
SELECT book_id, stock FROM books WHERE book_id = 1;   

-- ===== Task 6 cursor with a price threshold =====
DROP PROCEDURE IF EXISTS e12_price_threshold;
DELIMITER //
CREATE PROCEDURE e12_price_threshold(IN p_price DECIMAL(10,2))
BEGIN
    DECLARE done BOOLEAN DEFAULT FALSE;
    DECLARE v_price DECIMAL(10,2);
    DECLARE below_count INT DEFAULT 0;
    DECLARE at_or_above_count INT DEFAULT 0;
    DECLARE cur CURSOR FOR SELECT price FROM books ORDER BY book_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    OPEN cur;
    read_prices: LOOP
        FETCH cur INTO v_price;
        IF done THEN
            LEAVE read_prices;
        END IF;
        IF v_price IS NOT NULL THEN
            IF v_price < p_price THEN
                SET below_count = below_count + 1;
            ELSE
                SET at_or_above_count = at_or_above_count + 1;
            END IF;
        END IF;
    END LOOP;
    CLOSE cur;
    SELECT p_price AS threshold, below_count, at_or_above_count;
END //
DELIMITER ;

CALL e12_price_threshold(50.00);   
SELECT SUM(price < 50.00) AS below_count,
       SUM(price >= 50.00) AS at_or_above_count
FROM books WHERE price IS NOT NULL;