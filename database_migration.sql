-- Database Migration Script: Add cheque_no column to tables and reg_debt to family table
-- Run this script to add cheque number support and registration debt tracking to the family manager app

-- Add cheque_no column to common_receipt table
ALTER TABLE common_receipt ADD COLUMN cheque_no TEXT;

-- Add cheque_no column to expenses table  
ALTER TABLE expenses ADD COLUMN cheque_no TEXT;

-- Add reg_debt column to family table
ALTER TABLE family ADD COLUMN reg_debt REAL DEFAULT 0;

-- Initialize reg_debt with current debt values for existing families
UPDATE family SET reg_debt = debt;

-- Update existing records to have NULL values for cheque_no (already handled by ALTER TABLE)
-- No need for UPDATE statements as new columns default to NULL

-- Verify the changes
PRAGMA table_info(common_receipt);
PRAGMA table_info(expenses);
PRAGMA table_info(family); 