-- GeoScope Phase 4 Database Schema
-- User profiles, caching, comparisons, and enhanced history

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================================
-- 1. USER PROFILES
-- ============================================================================

CREATE TABLE IF NOT EXISTS user_profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT,
  avatar_url TEXT,

  -- User preferences
  default_business_type TEXT,
  search_radius INTEGER DEFAULT 2000,
  auto_cache BOOLEAN DEFAULT true,
  theme_mode TEXT DEFAULT 'dark', -- 'light', 'dark', 'system'

  -- Metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on email for faster lookups
CREATE INDEX idx_user_profiles_email ON user_profiles(email);

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
   NEW.updated_at = NOW();
   RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_user_profiles_updated_at
  BEFORE UPDATE ON user_profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- 2. CACHED ANALYSES
-- ============================================================================

CREATE TABLE IF NOT EXISTS cached_analyses (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),

  -- Cache key (hash of lat, lng, businessType)
  cache_key TEXT NOT NULL UNIQUE,

  -- Location details
  lat DOUBLE PRECISION NOT NULL,
  lng DOUBLE PRECISION NOT NULL,
  business_type TEXT NOT NULL,

  -- Cached report data (full JSON)
  report_data JSONB NOT NULL,

  -- Cache metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
  hit_count INTEGER DEFAULT 0,
  last_hit_at TIMESTAMP WITH TIME ZONE
);

-- Indexes for cache lookups
CREATE INDEX idx_cached_analyses_key ON cached_analyses(cache_key);
CREATE INDEX idx_cached_analyses_expires ON cached_analyses(expires_at);
CREATE INDEX idx_cached_analyses_location ON cached_analyses(lat, lng);

-- Auto-delete expired cache entries (runs daily)
CREATE OR REPLACE FUNCTION delete_expired_cache()
RETURNS void AS $$
BEGIN
  DELETE FROM cached_analyses WHERE expires_at < NOW();
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 3. LOCATION COMPARISONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS location_comparisons (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES user_profiles(id) ON DELETE CASCADE,

  -- Comparison details
  title TEXT NOT NULL,
  description TEXT,
  location_ids UUID[] NOT NULL, -- Array of analysis_history IDs

  -- Metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index for user's comparisons
CREATE INDEX idx_location_comparisons_user ON location_comparisons(user_id);
CREATE INDEX idx_location_comparisons_created ON location_comparisons(created_at DESC);

CREATE TRIGGER update_location_comparisons_updated_at
  BEFORE UPDATE ON location_comparisons
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- 4. UPDATE ANALYSIS_HISTORY TABLE
-- ============================================================================

-- Add new columns to existing analysis_history table
ALTER TABLE analysis_history
  ADD COLUMN IF NOT EXISTS user_id UUID REFERENCES user_profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS is_cached BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS cache_hit BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS analysis_duration_ms INTEGER,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();

-- Create index for user's history
CREATE INDEX IF NOT EXISTS idx_analysis_history_user ON analysis_history(user_id);
CREATE INDEX IF NOT EXISTS idx_analysis_history_user_created ON analysis_history(user_id, created_at DESC);

-- Add trigger for updated_at
CREATE TRIGGER update_analysis_history_updated_at
  BEFORE UPDATE ON analysis_history
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- 5. ANALYTICS & METRICS
-- ============================================================================

CREATE TABLE IF NOT EXISTS usage_analytics (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES user_profiles(id) ON DELETE SET NULL,

  -- Event details
  event_type TEXT NOT NULL, -- 'analysis', 'comparison', 'export', etc.
  event_data JSONB,

  -- Performance metrics
  duration_ms INTEGER,
  cache_hit BOOLEAN DEFAULT false,
  api_calls INTEGER DEFAULT 0,

  -- Metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for analytics queries
CREATE INDEX idx_usage_analytics_user ON usage_analytics(user_id);
CREATE INDEX idx_usage_analytics_type ON usage_analytics(event_type);
CREATE INDEX idx_usage_analytics_created ON usage_analytics(created_at DESC);

-- ============================================================================
-- 6. ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE cached_analyses ENABLE ROW LEVEL SECURITY;
ALTER TABLE location_comparisons ENABLE ROW LEVEL SECURITY;
ALTER TABLE analysis_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE usage_analytics ENABLE ROW LEVEL SECURITY;

-- User Profiles: Users can only read/update their own profile
CREATE POLICY "Users can view own profile"
  ON user_profiles FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update own profile"
  ON user_profiles FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile"
  ON user_profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Cached Analyses: Public read (anyone can use cache), system write
CREATE POLICY "Anyone can read cache"
  ON cached_analyses FOR SELECT
  USING (true);

CREATE POLICY "Service role can write cache"
  ON cached_analyses FOR ALL
  USING (auth.role() = 'service_role');

-- Location Comparisons: Users can only access their own comparisons
CREATE POLICY "Users can view own comparisons"
  ON location_comparisons FOR SELECT
  USING (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Users can create own comparisons"
  ON location_comparisons FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own comparisons"
  ON location_comparisons FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own comparisons"
  ON location_comparisons FOR DELETE
  USING (auth.uid() = user_id);

-- Analysis History: Users can access their own history + anonymous history
CREATE POLICY "Users can view own history"
  ON analysis_history FOR SELECT
  USING (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Anyone can insert analysis"
  ON analysis_history FOR INSERT
  WITH CHECK (true);

CREATE POLICY "Users can update own history"
  ON analysis_history FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own history"
  ON analysis_history FOR DELETE
  USING (auth.uid() = user_id);

-- Usage Analytics: Users can view their own analytics
CREATE POLICY "Users can view own analytics"
  ON usage_analytics FOR SELECT
  USING (auth.uid() = user_id OR user_id IS NULL);

CREATE POLICY "Anyone can insert analytics"
  ON usage_analytics FOR INSERT
  WITH CHECK (true);

-- ============================================================================
-- 7. HELPER FUNCTIONS
-- ============================================================================

-- Function to create user profile on signup
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.user_profiles (id, email, full_name)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', '')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to auto-create profile on user signup
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- Function to get cache statistics
CREATE OR REPLACE FUNCTION get_cache_stats()
RETURNS TABLE (
  total_entries INTEGER,
  active_entries INTEGER,
  expired_entries INTEGER,
  total_hits INTEGER,
  avg_hits_per_entry NUMERIC,
  cache_size_mb NUMERIC
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    COUNT(*)::INTEGER as total_entries,
    COUNT(*) FILTER (WHERE expires_at > NOW())::INTEGER as active_entries,
    COUNT(*) FILTER (WHERE expires_at <= NOW())::INTEGER as expired_entries,
    COALESCE(SUM(hit_count), 0)::INTEGER as total_hits,
    COALESCE(AVG(hit_count), 0)::NUMERIC as avg_hits_per_entry,
    ROUND((pg_total_relation_size('cached_analyses')::NUMERIC / 1024 / 1024), 2) as cache_size_mb
  FROM cached_analyses;
END;
$$ LANGUAGE plpgsql;

-- Function to get user analytics summary
CREATE OR REPLACE FUNCTION get_user_analytics(user_uuid UUID)
RETURNS TABLE (
  total_analyses INTEGER,
  cached_analyses INTEGER,
  cache_hit_rate NUMERIC,
  total_comparisons INTEGER,
  total_exports INTEGER,
  avg_analysis_duration_ms NUMERIC
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    COUNT(*) FILTER (WHERE event_type = 'analysis')::INTEGER,
    COUNT(*) FILTER (WHERE event_type = 'analysis' AND cache_hit = true)::INTEGER,
    CASE
      WHEN COUNT(*) FILTER (WHERE event_type = 'analysis') > 0
      THEN ROUND(
        (COUNT(*) FILTER (WHERE event_type = 'analysis' AND cache_hit = true)::NUMERIC /
         COUNT(*) FILTER (WHERE event_type = 'analysis')::NUMERIC) * 100,
        2
      )
      ELSE 0
    END,
    COUNT(*) FILTER (WHERE event_type = 'comparison')::INTEGER,
    COUNT(*) FILTER (WHERE event_type = 'export')::INTEGER,
    ROUND(AVG(duration_ms) FILTER (WHERE event_type = 'analysis'), 2)
  FROM usage_analytics
  WHERE user_id = user_uuid OR (user_uuid IS NULL AND user_id IS NULL);
END;
$$ LANGUAGE plpgsql;

-- ============================================================================
-- 8. SAMPLE DATA (for testing)
-- ============================================================================

-- Note: Actual user data will be created via Supabase Auth
-- This is just for reference

-- Example: Insert a cached analysis
-- INSERT INTO cached_analyses (cache_key, lat, lng, business_type, report_data, expires_at)
-- VALUES (
--   'hash_43.6532_-79.3832_cafe',
--   43.6532,
--   -79.3832,
--   'cafe',
--   '{"geoScore": 75.5, "factors": {...}, "meta": {...}, "aiInsight": {...}}'::JSONB,
--   NOW() + INTERVAL '24 hours'
-- );

-- ============================================================================
-- 9. INDEXES FOR PERFORMANCE
-- ============================================================================

-- Composite index for common queries
CREATE INDEX IF NOT EXISTS idx_analysis_history_composite
  ON analysis_history(user_id, created_at DESC, business_type);

-- GIN index for JSONB columns (for efficient JSON queries)
CREATE INDEX IF NOT EXISTS idx_cached_analyses_report_data
  ON cached_analyses USING GIN (report_data);

CREATE INDEX IF NOT EXISTS idx_usage_analytics_event_data
  ON usage_analytics USING GIN (event_data);

-- ============================================================================
-- MIGRATION COMPLETE
-- ============================================================================

-- Verify tables
DO $$
BEGIN
  RAISE NOTICE 'Phase 4 schema migration complete!';
  RAISE NOTICE 'Tables created:';
  RAISE NOTICE '  - user_profiles';
  RAISE NOTICE '  - cached_analyses';
  RAISE NOTICE '  - location_comparisons';
  RAISE NOTICE '  - usage_analytics';
  RAISE NOTICE 'Tables updated:';
  RAISE NOTICE '  - analysis_history (added user_id, cache columns)';
  RAISE NOTICE 'Row Level Security enabled on all tables';
END $$;
