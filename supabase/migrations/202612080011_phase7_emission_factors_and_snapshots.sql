-- ============================================================================
-- Phase 7: Centralized Emission Factors (#15) & Calculation Snapshots (#16)
-- Independent CarbonTrack mobile_app schema
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Table #15: public.emission_factors
-- Centralized, versioned GHG conversion coefficients
-- ----------------------------------------------------------------------------
CREATE TABLE public.emission_factors (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category text NOT NULL CHECK (
    category IN (
      'vehicle',
      'energy',
      'generator',
      'lpg',
      'paper',
      'solar',
      'tree',
      'waste'
    )
  ),
  factor_key text NOT NULL CHECK (char_length(trim(factor_key)) > 0),
  factor_value numeric(14, 6) NOT NULL CHECK (factor_value >= 0),
  unit text NOT NULL CHECK (char_length(trim(unit)) > 0),
  default_scope text NOT NULL CHECK (
    default_scope IN ('Scope 1', 'Scope 2', 'Scope 3', 'Renewable', 'Offset')
  ),
  source text NOT NULL,
  region text NOT NULL DEFAULT 'India',
  version text NOT NULL DEFAULT 'v1.0.0',
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (category, factor_key, version)
);

CREATE INDEX idx_emission_factors_lookup
  ON public.emission_factors(category, factor_key, is_active);

CREATE TRIGGER trg_emission_factors_updated_at
  BEFORE UPDATE ON public.emission_factors
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

GRANT SELECT ON public.emission_factors TO authenticated;

ALTER TABLE public.emission_factors ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can read emission factors"
  ON public.emission_factors
  FOR SELECT
  TO authenticated
  USING (true);

-- Seed authoritative v1.0.0 factors
INSERT INTO public.emission_factors
  (category, factor_key, factor_value, unit, default_scope, source, region, version, is_active)
VALUES
  -- Vehicles
  ('vehicle', 'petrol', 2.314000, 'kg_co2e_per_litre', 'Scope 1', 'IPCC 2006 / MoEFCC India', 'India', 'v1.0.0', true),
  ('vehicle', 'diesel', 2.684000, 'kg_co2e_per_litre', 'Scope 1', 'IPCC 2006 / MoEFCC India', 'India', 'v1.0.0', true),
  ('vehicle', 'cng', 2.314000, 'kg_co2e_per_unit', 'Scope 1', 'IPCC 2006 / MoEFCC India', 'India', 'v1.0.0', true),
  ('vehicle', 'electric', 0.000000, 'kg_co2e_per_unit', 'Scope 2', 'Zero Tailpipe Standard', 'India', 'v1.0.0', true),
  ('vehicle', 'day-factor', 0.048500, 'multiplier_per_km', 'Scope 1', 'CarbonTrack Fleet Methodology', 'India', 'v1.0.0', true),
  -- Energy (Generators excluded)
  ('energy', 'purchased-grid', 0.792000, 'kg_co2e_per_kwh', 'Scope 2', 'CEA India CO2 Baseline Database', 'India', 'v1.0.0', true),
  ('energy', 'coal-power', 1.000000, 'kg_co2e_per_kwh', 'Scope 2', 'IPCC Coal Grid Benchmark', 'India', 'v1.0.0', true),
  ('energy', 'natural-gas', 0.450000, 'kg_co2e_per_kwh', 'Scope 1', 'IPCC Natural Gas Direct Combustion', 'India', 'v1.0.0', true),
  ('energy', 'solar-power', 0.000000, 'kg_co2e_per_kwh', 'Renewable', 'Zero Operational Grid Emission', 'India', 'v1.0.0', true),
  ('energy', 'wind-power', 0.000000, 'kg_co2e_per_kwh', 'Renewable', 'Zero Operational Grid Emission', 'India', 'v1.0.0', true),
  -- Generators (Scope 1 Direct Combustion)
  ('generator', 'diesel', 2.684000, 'kg_co2e_per_litre', 'Scope 1', 'IPCC 2006 Diesel Combustion', 'India', 'v1.0.0', true),
  ('generator', 'petrol', 2.314000, 'kg_co2e_per_litre', 'Scope 1', 'IPCC 2006 Petrol Combustion', 'India', 'v1.0.0', true),
  ('generator', 'natural-gas', 2.020000, 'kg_co2e_per_unit', 'Scope 1', 'IPCC 2006 Natural Gas Combustion', 'India', 'v1.0.0', true),
  -- LPG (Scope 1 Direct Combustion)
  ('lpg', 'lpg', 2.988000, 'kg_co2e_per_kg', 'Scope 1', 'IPCC 2006 / MoEFCC India', 'India', 'v1.0.0', true),
  -- Paper (Scope 3 Value Chain)
  ('paper', 'paper', 3.591000, 'kg_co2e_per_kg', 'Scope 3', 'DEFRA / Ecoinvent Paper Standard', 'Global', 'v1.0.0', true),
  ('paper', 'student-baseline-kg', 0.750000, 'kg_paper_per_student_yr', 'Scope 3', 'Institutional Academic Benchmark', 'India', 'v1.0.0', true),
  -- Solar PV Clean Offset
  ('solar', 'solar-offset', 0.792000, 'kg_co2e_saved_per_kwh', 'Offset', 'CEA India Grid Displacement Factor', 'India', 'v1.0.0', true),
  -- Native Trees (kg CO2 absorbed per tree per year)
  ('tree', 'cluster-fig', 45.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'banyan', 60.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'neem', 52.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'peepal', 50.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'almond', 42.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'palm', 15.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'rosewood', 32.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'guava', 25.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'ashoka', 25.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'jasmine', 2.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'thuja', 25.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'tamarind', 37.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'mango', 62.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'coconut', 60.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'gulmohar', 22.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'potted-plants', 2.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  -- Extended Trees
  ('tree', 'teak', 15.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'oak', 22.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'pine', 18.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'eucalyptus', 25.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'bamboo', 12.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'mahogany', 23.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'maple', 21.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'birch', 16.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'cedar', 15.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'sandalwood', 10.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'ash', 20.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'elm', 22.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'cherry', 14.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'apple', 12.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'jackfruit', 19.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'India', 'v1.0.0', true),
  ('tree', 'ficus', 35.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'acacia', 15.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'rose', 0.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'hibiscus', 1.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'bougainvillea', 1.500000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'cypress', 12.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'fir', 15.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'redwood', 45.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  ('tree', 'spruce', 14.000000, 'kg_co2_per_tree_yr', 'Offset', 'Botanical Sequestration Standard', 'Global', 'v1.0.0', true),
  -- Waste Recycling Avoided Emissions
  ('waste', 'paper', 1.370000, 'kg_co2e_saved_per_kg', 'Offset', 'EPA WARM / DEFRA Waste Recycling', 'Global', 'v1.0.0', true),
  ('waste', 'plastic', 1.800000, 'kg_co2e_saved_per_kg', 'Offset', 'EPA WARM / DEFRA Waste Recycling', 'Global', 'v1.0.0', true),
  ('waste', 'organic', 0.500000, 'kg_co2e_saved_per_kg', 'Offset', 'EPA WARM Composting Offset', 'Global', 'v1.0.0', true),
  ('waste', 'metal', 8.500000, 'kg_co2e_saved_per_kg', 'Offset', 'EPA WARM Metal Recovery', 'Global', 'v1.0.0', true),
  ('waste', 'glass', 0.350000, 'kg_co2e_saved_per_kg', 'Offset', 'EPA WARM Glass Recycling', 'Global', 'v1.0.0', true),
  ('waste', 'ewaste', 2.200000, 'kg_co2e_saved_per_kg', 'Offset', 'E-Waste Material Recovery', 'Global', 'v1.0.0', true),
  ('waste', 'battery', 1.500000, 'kg_co2e_saved_per_kg', 'Offset', 'Battery Recycling Credit', 'Global', 'v1.0.0', true),
  ('waste', 'biomedical', 0.200000, 'kg_co2e_saved_per_kg', 'Offset', 'Controlled Treatment Credit', 'Global', 'v1.0.0', true),
  ('waste', 'hazardous', 0.300000, 'kg_co2e_saved_per_kg', 'Offset', 'Hazardous Recovery Credit', 'Global', 'v1.0.0', true)
ON CONFLICT (category, factor_key, version) DO UPDATE SET
  factor_value = EXCLUDED.factor_value,
  unit = EXCLUDED.unit,
  default_scope = EXCLUDED.default_scope,
  source = EXCLUDED.source,
  region = EXCLUDED.region,
  is_active = EXCLUDED.is_active;

-- ----------------------------------------------------------------------------
-- Table #16: public.calculation_snapshots
-- Persisted verified GHG inventory snapshot per institution & reporting period
-- ----------------------------------------------------------------------------
CREATE TABLE public.calculation_snapshots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_id uuid NOT NULL REFERENCES public.institutions(id) ON DELETE RESTRICT,
  reporting_period_id uuid NOT NULL REFERENCES public.reporting_periods(id) ON DELETE RESTRICT,
  scope1_kg numeric(16, 4) NOT NULL DEFAULT 0,
  scope2_kg numeric(16, 4) NOT NULL DEFAULT 0,
  scope3_kg numeric(16, 4) NOT NULL DEFAULT 0,
  gross_emissions_kg numeric(16, 4) NOT NULL DEFAULT 0,
  total_offsets_kg numeric(16, 4) NOT NULL DEFAULT 0,
  net_emissions_kg numeric(16, 4) NOT NULL DEFAULT 0,
  vehicle_kg numeric(16, 4) NOT NULL DEFAULT 0,
  energy_kg numeric(16, 4) NOT NULL DEFAULT 0,
  generator_kg numeric(16, 4) NOT NULL DEFAULT 0,
  lpg_kg numeric(16, 4) NOT NULL DEFAULT 0,
  paper_kg numeric(16, 4) NOT NULL DEFAULT 0,
  solar_offset_kg numeric(16, 4) NOT NULL DEFAULT 0,
  tree_sink_kg numeric(16, 4) NOT NULL DEFAULT 0,
  waste_offset_kg numeric(16, 4) NOT NULL DEFAULT 0,
  include_student_paper_baseline boolean NOT NULL DEFAULT true,
  per_capita_kg numeric(14, 4) NOT NULL DEFAULT 0,
  per_sqm_kg numeric(14, 4) NOT NULL DEFAULT 0,
  breakdown_json jsonb NOT NULL DEFAULT '{}'::jsonb,
  monthly_series_json jsonb NOT NULL DEFAULT '[]'::jsonb,
  factor_version text NOT NULL DEFAULT 'v1.0.0',
  calculation_version text NOT NULL DEFAULT 'calc-v1.0.0',
  calculated_by uuid NULL REFERENCES auth.users(id) ON DELETE SET NULL,
  calculated_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (institution_id, reporting_period_id)
);

CREATE INDEX idx_calc_snapshots_inst_period
  ON public.calculation_snapshots(institution_id, reporting_period_id);

CREATE TRIGGER trg_calculation_snapshots_updated_at
  BEFORE UPDATE ON public.calculation_snapshots
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

GRANT SELECT ON public.calculation_snapshots TO authenticated;

ALTER TABLE public.calculation_snapshots ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Active members can view institution calculation snapshots"
  ON public.calculation_snapshots
  FOR SELECT
  TO authenticated
  USING (public.is_active_member(institution_id));

-- ----------------------------------------------------------------------------
-- RPC: public.recompute_calculation_snapshot(...)
-- Server-side deterministic calculation using public.emission_factors
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.recompute_calculation_snapshot(
  p_institution_id uuid,
  p_reporting_period_id uuid,
  p_include_student_baseline boolean DEFAULT true
)
RETURNS public.calculation_snapshots
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_inst public.institutions;
  v_period public.reporting_periods;
  v_snapshot public.calculation_snapshots;

  v_day_factor numeric := 0.0485;
  v_lpg_factor numeric := 2.988;
  v_paper_factor numeric := 3.591;
  v_student_factor numeric := 0.75;
  v_solar_factor numeric := 0.792;

  v_veh_s1 numeric := 0;
  v_veh_s2 numeric := 0;
  v_veh_s3 numeric := 0;
  v_veh_total numeric := 0;

  v_eng_s1 numeric := 0;
  v_eng_s2 numeric := 0;
  v_eng_total numeric := 0;

  v_gen_s1 numeric := 0;
  v_lpg_s1 numeric := 0;
  v_paper_dept_kg numeric := 0;
  v_paper_student_kg numeric := 0;
  v_paper_total numeric := 0;

  v_solar_kg numeric := 0;
  v_tree_kg numeric := 0;
  v_waste_kg numeric := 0;

  v_s1 numeric := 0;
  v_s2 numeric := 0;
  v_s3 numeric := 0;
  v_gross numeric := 0;
  v_offsets numeric := 0;
  v_net numeric := 0;
  v_per_capita numeric := 0;
  v_per_sqm numeric := 0;
  v_monthly_series jsonb := '[]'::jsonb;
  v_breakdown jsonb := '{}'::jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF NOT public.is_active_member(p_institution_id) THEN
    RAISE EXCEPTION 'You are not an active member of this institution';
  END IF;

  IF public.has_role(p_institution_id, ARRAY['viewer']) THEN
    RAISE EXCEPTION 'Viewers cannot modify or save calculation snapshots';
  END IF;

  SELECT * INTO v_inst FROM public.institutions WHERE id = p_institution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Institution not found';
  END IF;

  SELECT * INTO v_period FROM public.reporting_periods WHERE id = p_reporting_period_id;
  IF NOT FOUND OR v_period.institution_id <> p_institution_id THEN
    RAISE EXCEPTION 'Reporting period does not belong to this institution';
  END IF;

  IF v_period.status = 'closed' THEN
    RAISE EXCEPTION 'Cannot recompute calculation snapshot for a closed reporting period';
  END IF;

  -- Resolve centralized scalars from public.emission_factors
  SELECT COALESCE(MAX(factor_value), 0.0485) INTO v_day_factor
  FROM public.emission_factors
  WHERE category = 'vehicle' AND factor_key = 'day-factor' AND version = 'v1.0.0' AND is_active = true;

  SELECT COALESCE(MAX(factor_value), 2.988) INTO v_lpg_factor
  FROM public.emission_factors
  WHERE category = 'lpg' AND factor_key = 'lpg' AND version = 'v1.0.0' AND is_active = true;

  SELECT COALESCE(MAX(factor_value), 3.591) INTO v_paper_factor
  FROM public.emission_factors
  WHERE category = 'paper' AND factor_key = 'paper' AND version = 'v1.0.0' AND is_active = true;

  SELECT COALESCE(MAX(factor_value), 0.75) INTO v_student_factor
  FROM public.emission_factors
  WHERE category = 'paper' AND factor_key = 'student-baseline-kg' AND version = 'v1.0.0' AND is_active = true;

  SELECT COALESCE(MAX(factor_value), 0.792) INTO v_solar_factor
  FROM public.emission_factors
  WHERE category = 'solar' AND factor_key = 'solar-offset' AND version = 'v1.0.0' AND is_active = true;

  -- 1. Vehicles
  SELECT
    COALESCE(SUM(CASE WHEN va.ownership_type = 'institute-owned' AND va.fuel_type <> 'electric'
      THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 2.314) * v_day_factor * va.operating_days_per_month ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN va.ownership_type = 'institute-owned' AND va.fuel_type = 'electric'
      THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 0.0) * v_day_factor * va.operating_days_per_month ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN va.ownership_type <> 'institute-owned'
      THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 2.314) * v_day_factor * va.operating_days_per_month ELSE 0 END), 0)
  INTO v_veh_s1, v_veh_s2, v_veh_s3
  FROM public.vehicle_activities va
  LEFT JOIN public.emission_factors ef
    ON ef.category = 'vehicle' AND ef.factor_key = va.fuel_type AND ef.version = 'v1.0.0' AND ef.is_active = true
  WHERE va.institution_id = p_institution_id AND va.reporting_period_id = p_reporting_period_id;

  v_veh_total := v_veh_s1 + v_veh_s2 + v_veh_s3;

  -- 2. Energy (Diesel generator excluded)
  SELECT
    COALESCE(SUM(CASE WHEN ea.energy_source = 'natural-gas'
      THEN ea.monthly_consumption_kwh * COALESCE(ef.factor_value, 0.45) ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN ea.energy_source IN ('purchased-grid', 'coal-power')
      THEN ea.monthly_consumption_kwh * COALESCE(ef.factor_value, 0.792) ELSE 0 END), 0)
  INTO v_eng_s1, v_eng_s2
  FROM public.energy_activities ea
  LEFT JOIN public.emission_factors ef
    ON ef.category = 'energy' AND ef.factor_key = ea.energy_source AND ef.version = 'v1.0.0' AND ef.is_active = true
  WHERE ea.institution_id = p_institution_id AND ea.reporting_period_id = p_reporting_period_id;

  v_eng_total := v_eng_s1 + v_eng_s2;

  -- 3. Generators (Scope 1)
  SELECT COALESCE(SUM(
    ga.monthly_fuel_consumption_litres * COALESCE(ef.factor_value, 2.684)
  ), 0)
  INTO v_gen_s1
  FROM public.generator_activities ga
  LEFT JOIN public.emission_factors ef
    ON ef.category = 'generator' AND ef.factor_key = ga.fuel_type AND ef.version = 'v1.0.0' AND ef.is_active = true
  WHERE ga.institution_id = p_institution_id AND ga.reporting_period_id = p_reporting_period_id;

  -- 4. LPG (Single factor 2.988 kg CO2e/kg LPG; double-factor bug removed)
  SELECT COALESCE(SUM(
    la.cylinder_count * la.cylinder_weight_kg * v_lpg_factor
  ), 0)
  INTO v_lpg_s1
  FROM public.lpg_activities la
  WHERE la.institution_id = p_institution_id AND la.reporting_period_id = p_reporting_period_id;

  -- 5. Paper (Departmental + optional Student Baseline)
  SELECT COALESCE(SUM(
    pa.ream_count * pa.ream_weight_kg * v_paper_factor
  ), 0)
  INTO v_paper_dept_kg
  FROM public.paper_activities pa
  WHERE pa.institution_id = p_institution_id AND pa.reporting_period_id = p_reporting_period_id;

  IF p_include_student_baseline AND COALESCE(v_inst.student_count, 0) > 0 THEN
    v_paper_student_kg := v_inst.student_count * v_student_factor * v_paper_factor;
  ELSE
    v_paper_student_kg := 0;
  END IF;
  v_paper_total := v_paper_dept_kg + v_paper_student_kg;

  -- 6. Solar PV Offsets
  SELECT COALESCE(SUM(
    sa.monthly_generation_kwh * v_solar_factor
  ), 0)
  INTO v_solar_kg
  FROM public.solar_activities sa
  WHERE sa.institution_id = p_institution_id AND sa.reporting_period_id = p_reporting_period_id;

  -- 7. Native Trees (Period inventory)
  SELECT COALESCE(SUM(
    ta.tree_count * CASE
      WHEN ta.species_key = 'other' THEN COALESCE(ta.custom_absorption_rate_kg, 25.0)
      ELSE COALESCE(ef.factor_value, ta.custom_absorption_rate_kg, 25.0)
    END
  ), 0)
  INTO v_tree_kg
  FROM public.tree_activities ta
  LEFT JOIN public.emission_factors ef
    ON ef.category = 'tree' AND ef.factor_key = ta.species_key AND ef.version = 'v1.0.0' AND ef.is_active = true
  WHERE ta.institution_id = p_institution_id AND ta.reporting_period_id = p_reporting_period_id;

  -- 8. Waste Recycling Offsets
  SELECT COALESCE(SUM(
    wa.monthly_recycled_kg * COALESCE(ef.factor_value, 0.50)
  ), 0)
  INTO v_waste_kg
  FROM public.waste_activities wa
  LEFT JOIN public.emission_factors ef
    ON ef.category = 'waste' AND ef.factor_key = wa.material_key AND ef.version = 'v1.0.0' AND ef.is_active = true
  WHERE wa.institution_id = p_institution_id AND wa.reporting_period_id = p_reporting_period_id;

  -- Totals & Unfloored Mathematical Net (negative allowed)
  v_s1 := v_veh_s1 + v_eng_s1 + v_gen_s1 + v_lpg_s1;
  v_s2 := v_veh_s2 + v_eng_s2;
  v_s3 := v_veh_s3 + v_paper_total;
  v_gross := v_s1 + v_s2 + v_s3;
  v_offsets := v_solar_kg + v_tree_kg + v_waste_kg;
  v_net := v_gross - v_offsets;

  IF COALESCE(v_inst.total_population, 0) > 0 THEN
    v_per_capita := v_net / v_inst.total_population;
  END IF;
  IF COALESCE(v_inst.built_up_area, 0) > 0 THEN
    v_per_sqm := v_net / v_inst.built_up_area;
  END IF;

  -- Monthly trend aggregation across all monthly activity tables
  WITH monthly_rows AS (
    SELECT
      va.reporting_month,
      CASE WHEN va.ownership_type = 'institute-owned' AND va.fuel_type <> 'electric'
        THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 2.314) * v_day_factor * va.operating_days_per_month ELSE 0 END AS s1_kg,
      CASE WHEN va.ownership_type = 'institute-owned' AND va.fuel_type = 'electric'
        THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 0.0) * v_day_factor * va.operating_days_per_month ELSE 0 END AS s2_kg,
      CASE WHEN va.ownership_type <> 'institute-owned'
        THEN va.vehicle_count * va.distance_km_per_day * COALESCE(ef.factor_value, 2.314) * v_day_factor * va.operating_days_per_month ELSE 0 END AS s3_kg,
      0::numeric AS off_kg
    FROM public.vehicle_activities va
    LEFT JOIN public.emission_factors ef
      ON ef.category = 'vehicle' AND ef.factor_key = va.fuel_type AND ef.version = 'v1.0.0' AND ef.is_active = true
    WHERE va.institution_id = p_institution_id AND va.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      ea.reporting_month,
      CASE WHEN ea.energy_source = 'natural-gas' THEN ea.monthly_consumption_kwh * COALESCE(ef.factor_value, 0.45) ELSE 0 END,
      CASE WHEN ea.energy_source IN ('purchased-grid', 'coal-power') THEN ea.monthly_consumption_kwh * COALESCE(ef.factor_value, 0.792) ELSE 0 END,
      0::numeric,
      0::numeric
    FROM public.energy_activities ea
    LEFT JOIN public.emission_factors ef
      ON ef.category = 'energy' AND ef.factor_key = ea.energy_source AND ef.version = 'v1.0.0' AND ef.is_active = true
    WHERE ea.institution_id = p_institution_id AND ea.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      ga.reporting_month,
      ga.monthly_fuel_consumption_litres * COALESCE(ef.factor_value, 2.684),
      0::numeric, 0::numeric, 0::numeric
    FROM public.generator_activities ga
    LEFT JOIN public.emission_factors ef
      ON ef.category = 'generator' AND ef.factor_key = ga.fuel_type AND ef.version = 'v1.0.0' AND ef.is_active = true
    WHERE ga.institution_id = p_institution_id AND ga.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      la.reporting_month,
      la.cylinder_count * la.cylinder_weight_kg * v_lpg_factor,
      0::numeric, 0::numeric, 0::numeric
    FROM public.lpg_activities la
    WHERE la.institution_id = p_institution_id AND la.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      pa.reporting_month,
      0::numeric, 0::numeric,
      pa.ream_count * pa.ream_weight_kg * v_paper_factor,
      0::numeric
    FROM public.paper_activities pa
    WHERE pa.institution_id = p_institution_id AND pa.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      sa.reporting_month,
      0::numeric, 0::numeric, 0::numeric,
      sa.monthly_generation_kwh * v_solar_factor
    FROM public.solar_activities sa
    WHERE sa.institution_id = p_institution_id AND sa.reporting_period_id = p_reporting_period_id

    UNION ALL

    SELECT
      wa.reporting_month,
      0::numeric, 0::numeric, 0::numeric,
      wa.monthly_recycled_kg * COALESCE(ef.factor_value, 0.50)
    FROM public.waste_activities wa
    LEFT JOIN public.emission_factors ef
      ON ef.category = 'waste' AND ef.factor_key = wa.material_key AND ef.version = 'v1.0.0' AND ef.is_active = true
    WHERE wa.institution_id = p_institution_id AND wa.reporting_period_id = p_reporting_period_id
  ),
  aggregated_months AS (
    SELECT
      reporting_month,
      ROUND(SUM(s1_kg), 4) AS scope1_kg,
      ROUND(SUM(s2_kg), 4) AS scope2_kg,
      ROUND(SUM(s3_kg), 4) AS scope3_kg,
      ROUND(SUM(s1_kg + s2_kg + s3_kg), 4) AS gross_kg,
      ROUND(SUM(off_kg), 4) AS offset_kg,
      ROUND(SUM(s1_kg + s2_kg + s3_kg - off_kg), 4) AS net_kg
    FROM monthly_rows
    GROUP BY reporting_month
    ORDER BY reporting_month ASC
  )
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'month', to_char(reporting_month, 'YYYY-MM-DD'),
        'scope1_kg', scope1_kg,
        'scope2_kg', scope2_kg,
        'scope3_kg', scope3_kg,
        'gross_kg', gross_kg,
        'offset_kg', offset_kg,
        'net_kg', net_kg
      )
      ORDER BY reporting_month ASC
    ),
    '[]'::jsonb
  ) INTO v_monthly_series
  FROM aggregated_months;

  v_breakdown := jsonb_build_object(
    'vehicle_scope1_kg', ROUND(v_veh_s1, 4),
    'vehicle_scope2_kg', ROUND(v_veh_s2, 4),
    'vehicle_scope3_kg', ROUND(v_veh_s3, 4),
    'energy_scope1_kg', ROUND(v_eng_s1, 4),
    'energy_scope2_kg', ROUND(v_eng_s2, 4),
    'paper_dept_kg', ROUND(v_paper_dept_kg, 4),
    'paper_student_baseline_kg', ROUND(v_paper_student_kg, 4),
    'student_count', COALESCE(v_inst.student_count, 0),
    'total_population', COALESCE(v_inst.total_population, 0),
    'built_up_area', COALESCE(v_inst.built_up_area, 0)
  );

  INSERT INTO public.calculation_snapshots (
    institution_id,
    reporting_period_id,
    scope1_kg,
    scope2_kg,
    scope3_kg,
    gross_emissions_kg,
    total_offsets_kg,
    net_emissions_kg,
    vehicle_kg,
    energy_kg,
    generator_kg,
    lpg_kg,
    paper_kg,
    solar_offset_kg,
    tree_sink_kg,
    waste_offset_kg,
    include_student_paper_baseline,
    per_capita_kg,
    per_sqm_kg,
    breakdown_json,
    monthly_series_json,
    factor_version,
    calculation_version,
    calculated_by,
    calculated_at
  )
  VALUES (
    p_institution_id,
    p_reporting_period_id,
    ROUND(v_s1, 4),
    ROUND(v_s2, 4),
    ROUND(v_s3, 4),
    ROUND(v_gross, 4),
    ROUND(v_offsets, 4),
    ROUND(v_net, 4),
    ROUND(v_veh_total, 4),
    ROUND(v_eng_total, 4),
    ROUND(v_gen_s1, 4),
    ROUND(v_lpg_s1, 4),
    ROUND(v_paper_total, 4),
    ROUND(v_solar_kg, 4),
    ROUND(v_tree_kg, 4),
    ROUND(v_waste_kg, 4),
    p_include_student_baseline,
    ROUND(v_per_capita, 4),
    ROUND(v_per_sqm, 4),
    v_breakdown,
    v_monthly_series,
    'v1.0.0',
    'calc-v1.0.0',
    v_uid,
    now()
  )
  ON CONFLICT (institution_id, reporting_period_id)
  DO UPDATE SET
    scope1_kg = EXCLUDED.scope1_kg,
    scope2_kg = EXCLUDED.scope2_kg,
    scope3_kg = EXCLUDED.scope3_kg,
    gross_emissions_kg = EXCLUDED.gross_emissions_kg,
    total_offsets_kg = EXCLUDED.total_offsets_kg,
    net_emissions_kg = EXCLUDED.net_emissions_kg,
    vehicle_kg = EXCLUDED.vehicle_kg,
    energy_kg = EXCLUDED.energy_kg,
    generator_kg = EXCLUDED.generator_kg,
    lpg_kg = EXCLUDED.lpg_kg,
    paper_kg = EXCLUDED.paper_kg,
    solar_offset_kg = EXCLUDED.solar_offset_kg,
    tree_sink_kg = EXCLUDED.tree_sink_kg,
    waste_offset_kg = EXCLUDED.waste_offset_kg,
    include_student_paper_baseline = EXCLUDED.include_student_paper_baseline,
    per_capita_kg = EXCLUDED.per_capita_kg,
    per_sqm_kg = EXCLUDED.per_sqm_kg,
    breakdown_json = EXCLUDED.breakdown_json,
    monthly_series_json = EXCLUDED.monthly_series_json,
    factor_version = EXCLUDED.factor_version,
    calculation_version = EXCLUDED.calculation_version,
    calculated_by = EXCLUDED.calculated_by,
    calculated_at = EXCLUDED.calculated_at
  RETURNING * INTO v_snapshot;

  RETURN v_snapshot;
END;
$$;

REVOKE ALL ON FUNCTION public.recompute_calculation_snapshot(uuid, uuid, boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.recompute_calculation_snapshot(uuid, uuid, boolean) TO authenticated;

NOTIFY pgrst, 'reload schema';

