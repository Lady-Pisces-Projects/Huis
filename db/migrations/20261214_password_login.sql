-- Only security-definer functions can access credential material.
CREATE TABLE huis.password_accounts (
  user_id uuid PRIMARY KEY REFERENCES huis.users(id) ON DELETE CASCADE,
  firm_id uuid NOT NULL REFERENCES huis.firms(id) ON DELETE CASCADE,
  username text UNIQUE NOT NULL CHECK (username ~ '^[a-z0-9._-]{4,64}$'),
  verifier text NOT NULL,
  generation uuid NOT NULL DEFAULT gen_random_uuid(),
  window_start timestamptz NOT NULL DEFAULT now(),
  attempts integer NOT NULL DEFAULT 0
);
ALTER TABLE huis.password_accounts OWNER TO huis_security;
REVOKE ALL ON huis.password_accounts FROM PUBLIC, huis_app;
ALTER TABLE huis.password_accounts ENABLE ROW LEVEL SECURITY;

CREATE FUNCTION huis.save_password(p_name text, p_hash text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, huis, pg_temp AS $$
DECLARE f uuid := huis.current_firm_id(); u uuid := huis.current_user_id();
BEGIN
  IF NOT EXISTS (SELECT 1 FROM huis.users WHERE id=u AND firm_id=f AND status='active')
     OR EXISTS (SELECT 1 FROM huis.firm_signin_rules WHERE firm_id=f)
  THEN RAISE EXCEPTION 'password access denied'; END IF;
  INSERT INTO huis.password_accounts(user_id,firm_id,username,verifier) VALUES(u,f,p_name,p_hash)
  ON CONFLICT(user_id) DO UPDATE SET username=p_name, verifier=p_hash, generation=gen_random_uuid(), attempts=0;
  INSERT INTO huis.audit_events(firm_id,actor_user_id,action,target_type,target_id)
    VALUES(f,u,'user.password_changed','user',u);
END $$;

CREATE FUNCTION huis.password_attempt(p_name text)
RETURNS TABLE(uid uuid,fid uuid,hash text,version_id uuid)
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, huis, pg_temp AS $$
  UPDATE huis.password_accounts a SET
    attempts=CASE WHEN window_start < now()-interval '15 minutes' THEN 1 ELSE attempts+1 END,
    window_start=CASE WHEN window_start < now()-interval '15 minutes' THEN now() ELSE window_start END
  WHERE a.username=p_name AND (attempts<8 OR window_start < now()-interval '15 minutes')
  RETURNING a.user_id,a.firm_id,a.verifier,a.generation
$$;

CREATE FUNCTION huis.password_current(p_id uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, huis, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM huis.password_accounts a
    WHERE a.user_id=huis.current_user_id() AND a.firm_id=huis.current_firm_id()
      AND a.generation=p_id AND NOT EXISTS (SELECT 1 FROM huis.firm_signin_rules r WHERE r.firm_id=a.firm_id))
$$;

CREATE FUNCTION huis.password_success(p_id uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, huis, pg_temp AS $$
BEGIN
  IF NOT huis.password_current(p_id) THEN RAISE EXCEPTION 'access denied'; END IF;
  UPDATE huis.password_accounts SET attempts=0 WHERE generation=p_id AND user_id=huis.current_user_id();
  INSERT INTO huis.audit_events(firm_id,actor_user_id,action,target_type,target_id)
    VALUES(huis.current_firm_id(),huis.current_user_id(),'user.password_login','user',huis.current_user_id());
END $$;
ALTER FUNCTION huis.save_password(text,text) OWNER TO huis_security;
REVOKE ALL ON FUNCTION huis.save_password(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION huis.save_password(text,text) TO huis_app;
ALTER FUNCTION huis.password_attempt(text) OWNER TO huis_security;
REVOKE ALL ON FUNCTION huis.password_attempt(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION huis.password_attempt(text) TO huis_app;
ALTER FUNCTION huis.password_current(uuid) OWNER TO huis_security;
REVOKE ALL ON FUNCTION huis.password_current(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION huis.password_current(uuid) TO huis_app;
ALTER FUNCTION huis.password_success(uuid) OWNER TO huis_security;
REVOKE ALL ON FUNCTION huis.password_success(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION huis.password_success(uuid) TO huis_app;
