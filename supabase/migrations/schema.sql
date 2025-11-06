-- GeoScope Database Schema
-- This file contains the database schema for the GeoScope application

-- Create analysis_history table
CREATE TABLE IF NOT EXISTS analysis_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    lat DOUBLE PRECISION NOT NULL,
    lng DOUBLE PRECISION NOT NULL,
    address TEXT,
    business_type TEXT,
    score_data JSONB NOT NULL,
    ai_insight JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on created_at for faster queries
CREATE INDEX IF NOT EXISTS idx_analysis_history_created_at
ON analysis_history(created_at DESC);

-- Create index on business_type for filtering
CREATE INDEX IF NOT EXISTS idx_analysis_history_business_type
ON analysis_history(business_type);

-- Create index on location for geospatial queries
CREATE INDEX IF NOT EXISTS idx_analysis_history_location
ON analysis_history(lat, lng);

-- Enable Row Level Security (optional for Phase 4 with auth)
-- ALTER TABLE analysis_history ENABLE ROW LEVEL SECURITY;

-- Create updated_at trigger
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_analysis_history_updated_at
    BEFORE UPDATE ON analysis_history
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Sample query to fetch recent analyses
-- SELECT * FROM analysis_history
-- ORDER BY created_at DESC
-- LIMIT 20;

-- Sample query to fetch analyses by business type
-- SELECT * FROM analysis_history
-- WHERE business_type = 'retail_store'
-- ORDER BY created_at DESC;

-- Sample query to delete old analyses (older than 90 days)
-- DELETE FROM analysis_history
-- WHERE created_at < NOW() - INTERVAL '90 days';
