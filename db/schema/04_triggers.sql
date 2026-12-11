-- 04_triggers.sql
SET search_path TO vasileva_food, exts;

CREATE OR REPLACE FUNCTION rating_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO vasileva_food, exts
AS $$
BEGIN
    IF TG_OP = 'UPDATE' AND (
        OLD.entity_type IS DISTINCT FROM NEW.entity_type
        OR OLD.entity_id IS DISTINCT FROM NEW.entity_id
    ) THEN
        RAISE EXCEPTION 'Запрещено переносить отзыв на другой объект (изменять entity_type или entity_id)';
    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        IF NEW.entity_type = 'блюдо' THEN
            UPDATE product
            SET rating = (
                SELECT avg(rating)
                FROM review
                WHERE entity_type = 'блюдо' AND entity_id = NEW.entity_id
            )
            WHERE product_id = NEW.entity_id;
        ELSIF NEW.entity_type = 'ресторан' THEN
            UPDATE restaurant
            SET rating = (
                SELECT avg(rating)
                FROM review
                WHERE entity_type = 'ресторан' AND entity_id = NEW.entity_id
            )
            WHERE restaurant_id = NEW.entity_id;
        END IF;
    ELSIF TG_OP = 'DELETE' THEN
        IF OLD.entity_type = 'блюдо' THEN
            UPDATE product
            SET rating = (
                SELECT avg(rating)
                FROM review
                WHERE entity_type = 'блюдо' AND entity_id = OLD.entity_id
            )
            WHERE product_id = OLD.entity_id;
        ELSIF OLD.entity_type = 'ресторан' THEN
            UPDATE restaurant
            SET rating = (
                SELECT avg(rating)
                FROM review
                WHERE entity_type = 'ресторан' AND entity_id = OLD.entity_id
            )
            WHERE restaurant_id = OLD.entity_id;
        END IF;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_rating_change ON review;
CREATE TRIGGER trg_rating_change
AFTER INSERT OR UPDATE OR DELETE ON review
FOR EACH ROW EXECUTE FUNCTION rating_change();
