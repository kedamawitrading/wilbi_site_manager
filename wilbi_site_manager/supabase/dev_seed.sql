-- Run only after verifying the live endpoint is zterorjmvxodsebfmygh.
-- In the same session, set wilbi.seed_project_ref to that verified reference.
-- Fixture setup does not require Auth users. Assign a manager in B4.
BEGIN;
DO $seed$
DECLARE
  fixture record;
  inserted_site uuid;
BEGIN
  IF current_setting('wilbi.seed_project_ref', true)
      IS DISTINCT FROM 'zterorjmvxodsebfmygh' THEN
    RAISE EXCEPTION 'Verify the development endpoint before running this seed';
  END IF;

  INSERT INTO public.installation_selection (id, status)
  VALUES (true, 'draft')
  ON CONFLICT (id) DO NOTHING;

  IF NOT EXISTS (
    SELECT FROM public.installation_selection
    WHERE id AND status = 'draft' FOR UPDATE
  ) THEN
    RAISE EXCEPTION 'Seed requires a draft installation selection';
  END IF;

  INSERT INTO public.installation_rounds (id, name, sequence, target_sites)
  VALUES
    ('a7000000-0000-4000-8000-000000000001', 'Synthetic Round 1', 1, 3),
    ('a7000000-0000-4000-8000-000000000002', 'Synthetic Round 2', 2, 3)
  ON CONFLICT (id) DO NOTHING;

  FOR fixture IN
    SELECT * FROM (VALUES
      ('a7000000-0000-4000-8000-000000000101', 'Fictional Site Alder', -1.275, 36.795, 1, 0),
      ('a7000000-0000-4000-8000-000000000102', 'Fictional Site Birch', -1.281, 36.808, 2, 0),
      ('a7000000-0000-4000-8000-000000000103', 'Fictional Site Cedar', -1.292, 36.821, 1, 2),
      ('a7000000-0000-4000-8000-000000000104', 'Fictional Site Dogwood', -1.301, 36.834, 2, 3),
      ('a7000000-0000-4000-8000-000000000105', 'Fictional Site Elm', -1.316, 36.849, 1, 6),
      ('a7000000-0000-4000-8000-000000000106', 'Fictional Site Fir', -1.328, 36.861, 2, 6)
    ) AS rows(id, name, latitude, longitude, round_number, checked_items)
  LOOP
    INSERT INTO public.sites (id, name, latitude, longitude, installation_round_id, status)
    VALUES (
      fixture.id::uuid, fixture.name, fixture.latitude, fixture.longitude,
      ('a7000000-0000-4000-8000-00000000000' || fixture.round_number)::uuid,
      (CASE fixture.checked_items
        WHEN 0 THEN 'pending'
        WHEN 6 THEN 'completed'
        ELSE 'in_progress'
      END)::public.installation_status
    )
    ON CONFLICT (id) DO NOTHING
    RETURNING id INTO inserted_site;

    IF inserted_site IS NOT NULL THEN
      -- The existing site insert trigger creates this checklist.
      UPDATE public.site_installation_checklists
      SET old_wayfinding_sign_dismantled = fixture.checked_items >= 1,
          old_lightbox_sign_dismantled = fixture.checked_items >= 2,
          new_wayfinding_sign_mounted = fixture.checked_items >= 3,
          new_lightbox_sign_mounted = fixture.checked_items >= 4,
          electrical_connection_tested = fixture.checked_items >= 5,
          mounting_fitting_tested = fixture.checked_items >= 6
      WHERE site_id = inserted_site;
      IF NOT FOUND THEN
        RAISE EXCEPTION 'Missing checklist for synthetic site %', inserted_site;
      END IF;
    END IF;
  END LOOP;
END
$seed$;
COMMIT;
