-- member: 1.0.0-beta fresh-install schema. Not an upgrade path.
-- Apply through the migration runner; never edit after this baseline is released.
SET search_path = public;
--
--


SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: member_addresses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_addresses (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    name character varying(64) NOT NULL,
    mobile character varying(32) NOT NULL,
    area_code character varying(16),
    detail_address character varying(512) NOT NULL,
    default_status smallint DEFAULT 0 NOT NULL,
    deleted smallint DEFAULT 0 NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_addresses_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_addresses_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_addresses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_addresses_id_seq OWNED BY public.member_addresses.id;


--
-- Name: member_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_configs (
    id bigint NOT NULL,
    config_key character varying(128) NOT NULL,
    value text NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_configs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_configs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_configs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_configs_id_seq OWNED BY public.member_configs.id;


--
-- Name: member_groups; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_groups (
    id bigint NOT NULL,
    name character varying(64) NOT NULL,
    remark character varying(512),
    status smallint DEFAULT 0 NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_groups_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_groups_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_groups_id_seq OWNED BY public.member_groups.id;


--
-- Name: member_invite_codes; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_invite_codes (
    id bigint NOT NULL,
    code character varying(32) NOT NULL,
    owner_user_id bigint,
    max_uses integer DEFAULT 0 NOT NULL,
    used_count integer DEFAULT 0 NOT NULL,
    status smallint DEFAULT 1 NOT NULL,
    expires_at bigint,
    remark character varying(255),
    created_by bigint NOT NULL,
    created_at bigint NOT NULL,
    updated_at bigint NOT NULL,
    welcome_message text
);


--
-- Name: member_invite_codes_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_invite_codes_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_invite_codes_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_invite_codes_id_seq OWNED BY public.member_invite_codes.id;


--
-- Name: member_invite_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_invite_records (
    id bigint NOT NULL,
    code_id bigint NOT NULL,
    code character varying(32) NOT NULL,
    inviter_user_id bigint,
    invitee_user_id bigint NOT NULL,
    register_mode character varying(32) NOT NULL,
    register_identifier_masked character varying(64),
    bind_scene smallint NOT NULL,
    auto_friend_status smallint DEFAULT 0 NOT NULL,
    auto_friend_error character varying(255),
    bound_at bigint NOT NULL
);


--
-- Name: member_invite_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_invite_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_invite_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_invite_records_id_seq OWNED BY public.member_invite_records.id;


--
-- Name: member_level_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_level_records (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    level_id bigint NOT NULL,
    level integer DEFAULT 0 NOT NULL,
    reason character varying(255),
    description character varying(512),
    created_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_level_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_level_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_level_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_level_records_id_seq OWNED BY public.member_level_records.id;


--
-- Name: member_levels; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_levels (
    id bigint NOT NULL,
    name character varying(64) NOT NULL,
    level integer DEFAULT 0 NOT NULL,
    experience integer DEFAULT 0 NOT NULL,
    discount integer DEFAULT 100 NOT NULL,
    icon character varying(512),
    status smallint DEFAULT 0 NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_levels_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_levels_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_levels_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_levels_id_seq OWNED BY public.member_levels.id;


--
-- Name: member_point_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_point_records (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    biz_type smallint DEFAULT 0 NOT NULL,
    biz_id character varying(128),
    title character varying(128) NOT NULL,
    point integer DEFAULT 0 NOT NULL,
    total_point integer DEFAULT 0 NOT NULL,
    description character varying(512),
    created_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_point_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_point_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_point_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_point_records_id_seq OWNED BY public.member_point_records.id;


--
-- Name: member_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_profiles (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    level_id bigint,
    experience bigint DEFAULT 0 NOT NULL,
    point integer DEFAULT 0 NOT NULL,
    group_id bigint,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_profiles_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_profiles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_profiles_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_profiles_id_seq OWNED BY public.member_profiles.id;


--
-- Name: member_sign_in_configs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_sign_in_configs (
    id bigint NOT NULL,
    day integer DEFAULT 0 NOT NULL,
    point integer DEFAULT 0 NOT NULL,
    experience integer DEFAULT 0 NOT NULL,
    status smallint DEFAULT 0 NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL,
    cash_amount bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_sign_in_configs_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_sign_in_configs_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_sign_in_configs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_sign_in_configs_id_seq OWNED BY public.member_sign_in_configs.id;


--
-- Name: member_sign_in_records; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_sign_in_records (
    id bigint NOT NULL,
    user_id bigint NOT NULL,
    day integer DEFAULT 0 NOT NULL,
    point integer DEFAULT 0 NOT NULL,
    experience integer DEFAULT 0 NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    cash_amount bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_sign_in_records_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_sign_in_records_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_sign_in_records_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_sign_in_records_id_seq OWNED BY public.member_sign_in_records.id;


--
-- Name: member_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.member_tags (
    id bigint NOT NULL,
    name character varying(64) NOT NULL,
    created_at bigint DEFAULT 0 NOT NULL,
    updated_at bigint DEFAULT 0 NOT NULL
);


--
-- Name: member_tags_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.member_tags_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: member_tags_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.member_tags_id_seq OWNED BY public.member_tags.id;


--
-- Name: member_addresses id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_addresses ALTER COLUMN id SET DEFAULT nextval('public.member_addresses_id_seq'::regclass);


--
-- Name: member_configs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_configs ALTER COLUMN id SET DEFAULT nextval('public.member_configs_id_seq'::regclass);


--
-- Name: member_groups id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_groups ALTER COLUMN id SET DEFAULT nextval('public.member_groups_id_seq'::regclass);


--
-- Name: member_invite_codes id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_codes ALTER COLUMN id SET DEFAULT nextval('public.member_invite_codes_id_seq'::regclass);


--
-- Name: member_invite_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_records ALTER COLUMN id SET DEFAULT nextval('public.member_invite_records_id_seq'::regclass);


--
-- Name: member_level_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_level_records ALTER COLUMN id SET DEFAULT nextval('public.member_level_records_id_seq'::regclass);


--
-- Name: member_levels id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_levels ALTER COLUMN id SET DEFAULT nextval('public.member_levels_id_seq'::regclass);


--
-- Name: member_point_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_point_records ALTER COLUMN id SET DEFAULT nextval('public.member_point_records_id_seq'::regclass);


--
-- Name: member_profiles id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_profiles ALTER COLUMN id SET DEFAULT nextval('public.member_profiles_id_seq'::regclass);


--
-- Name: member_sign_in_configs id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_sign_in_configs ALTER COLUMN id SET DEFAULT nextval('public.member_sign_in_configs_id_seq'::regclass);


--
-- Name: member_sign_in_records id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_sign_in_records ALTER COLUMN id SET DEFAULT nextval('public.member_sign_in_records_id_seq'::regclass);


--
-- Name: member_tags id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_tags ALTER COLUMN id SET DEFAULT nextval('public.member_tags_id_seq'::regclass);


--
-- Name: member_addresses member_addresses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_addresses
    ADD CONSTRAINT member_addresses_pkey PRIMARY KEY (id);


--
-- Name: member_configs member_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_configs
    ADD CONSTRAINT member_configs_pkey PRIMARY KEY (id);


--
-- Name: member_groups member_groups_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_groups
    ADD CONSTRAINT member_groups_pkey PRIMARY KEY (id);


--
-- Name: member_invite_codes member_invite_codes_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_codes
    ADD CONSTRAINT member_invite_codes_code_key UNIQUE (code);


--
-- Name: member_invite_codes member_invite_codes_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_codes
    ADD CONSTRAINT member_invite_codes_pkey PRIMARY KEY (id);


--
-- Name: member_invite_records member_invite_records_invitee_user_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_records
    ADD CONSTRAINT member_invite_records_invitee_user_id_key UNIQUE (invitee_user_id);


--
-- Name: member_invite_records member_invite_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_invite_records
    ADD CONSTRAINT member_invite_records_pkey PRIMARY KEY (id);


--
-- Name: member_level_records member_level_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_level_records
    ADD CONSTRAINT member_level_records_pkey PRIMARY KEY (id);


--
-- Name: member_levels member_levels_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_levels
    ADD CONSTRAINT member_levels_pkey PRIMARY KEY (id);


--
-- Name: member_point_records member_point_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_point_records
    ADD CONSTRAINT member_point_records_pkey PRIMARY KEY (id);


--
-- Name: member_profiles member_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_profiles
    ADD CONSTRAINT member_profiles_pkey PRIMARY KEY (id);


--
-- Name: member_profiles member_profiles_user_uq; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_profiles
    ADD CONSTRAINT member_profiles_user_uq UNIQUE (user_id);


--
-- Name: member_sign_in_configs member_sign_in_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_sign_in_configs
    ADD CONSTRAINT member_sign_in_configs_pkey PRIMARY KEY (id);


--
-- Name: member_sign_in_records member_sign_in_records_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_sign_in_records
    ADD CONSTRAINT member_sign_in_records_pkey PRIMARY KEY (id);


--
-- Name: member_tags member_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.member_tags
    ADD CONSTRAINT member_tags_pkey PRIMARY KEY (id);


--
-- Name: idx_member_addresses_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_addresses_user ON public.member_addresses USING btree (user_id);


--
-- Name: idx_member_configs_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_member_configs_key ON public.member_configs USING btree (config_key);


--
-- Name: idx_member_invite_codes_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_invite_codes_owner ON public.member_invite_codes USING btree (owner_user_id);


--
-- Name: idx_member_invite_records_code; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_invite_records_code ON public.member_invite_records USING btree (code_id);


--
-- Name: idx_member_invite_records_inviter; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_invite_records_inviter ON public.member_invite_records USING btree (inviter_user_id);


--
-- Name: idx_member_level_records_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_level_records_user ON public.member_level_records USING btree (user_id);


--
-- Name: idx_member_point_records_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_point_records_user ON public.member_point_records USING btree (user_id);


--
-- Name: idx_member_profiles_group; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_profiles_group ON public.member_profiles USING btree (group_id);


--
-- Name: idx_member_profiles_level; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_profiles_level ON public.member_profiles USING btree (level_id);


--
-- Name: idx_member_sign_in_records_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_member_sign_in_records_user ON public.member_sign_in_records USING btree (user_id);


--
--


SET search_path = public;
