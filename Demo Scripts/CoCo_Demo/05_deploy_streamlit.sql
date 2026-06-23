/*=============================================================================
  SKI_RESORT CoCo Demo — Deploy Streamlit App (Backup)

  Purpose: Deploys the pre-built Streamlit app if live generation takes too long.
           Run this before the demo to have it ready as a fallback.

  Talk track (if using backup): "I ran this exact prompt in CoCo yesterday —
              here's the app it produced. Let me show you it running."
=============================================================================*/

USE DATABASE SKI_RESORT;
USE SCHEMA SEMANTIC;
USE WAREHOUSE ADHOC_WH;
USE ROLE DATA_ENGINEER;

-- Create a stage for the Streamlit app files
CREATE STAGE IF NOT EXISTS SKI_RESORT.SEMANTIC.STREAMLIT_STAGE
  DIRECTORY = (ENABLE = TRUE);

-- Upload the Python file to the stage
-- NOTE: Run this from SnowSQL or Snowsight upload:
-- PUT file:///path/to/04_streamlit_backup.py @SKI_RESORT.SEMANTIC.STREAMLIT_STAGE/lift_utilization_dashboard/ AUTO_COMPRESS=FALSE OVERWRITE=TRUE;

-- Create the Streamlit app
CREATE OR REPLACE STREAMLIT SKI_RESORT.SEMANTIC.LIFT_UTILIZATION_DASHBOARD
  ROOT_LOCATION = '@SKI_RESORT.SEMANTIC.STREAMLIT_STAGE/lift_utilization_dashboard'
  MAIN_FILE = '04_streamlit_backup.py'
  QUERY_WAREHOUSE = 'ADHOC_WH'
  COMMENT = 'Lift utilization dashboard — built by CoCo during demo';

-- Grant access
GRANT USAGE ON STREAMLIT SKI_RESORT.SEMANTIC.LIFT_UTILIZATION_DASHBOARD TO ROLE DATA_ENGINEER;
