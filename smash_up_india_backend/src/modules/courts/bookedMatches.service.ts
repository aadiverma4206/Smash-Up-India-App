import { dbPool } from "../../config/db.config.js";

export class BookedMatchesService {
  static async getBookedMatches(
    dateStr: string,
    sport?: string,
    courtId?: string,
  ) {
    try {
      const conditions: string[] = [];
      const values: any[] = [];
      let idx = 1;

      // Filter by match date safely
      if (dateStr && dateStr.trim().length > 0) {
        conditions.push(`g.match_date::text = $${idx++}`);
        values.push(dateStr.trim());
      } else {
        conditions.push(`g.match_date = CURRENT_DATE`);
      }

      // Active, booked matches only (not cancelled or rejected)
      conditions.push(`COALESCE(g.status, '') <> 'CANCELLED'`);
      conditions.push(`COALESCE(g.approval_status, '') <> 'REJECTED'`);

      // Sport / Court Filtering
      const sportUpper = (sport || "").trim().toUpperCase();
      const courtUpper = (courtId || "").trim().toUpperCase();

      if (sportUpper === "PICKLEBALL") {
        conditions.push(
          `(g.court_id ILIKE '%pickle%' OR COALESCE(crt.name, '') ILIKE '%pickle%' OR g.court_id IN ('pickle_court_1', 'pickle_court_2', 'pickle_court_3'))`,
        );
      } else if (sportUpper === "PADEL") {
        conditions.push(
          `(g.court_id ILIKE '%padel%' OR COALESCE(crt.name, '') ILIKE '%padel%' OR g.court_id = 'padel_court_1')`,
        );
      } else if (courtUpper && courtUpper !== "ALL") {
        conditions.push(`g.court_id::text = $${idx++}`);
        values.push(courtId);
      }

      const whereClause =
        conditions.length > 0 ? `WHERE ${conditions.join(" AND ")}` : "";

      const query = `
        SELECT
          g.id::text as id,
          g.title,
          g.creator_id::text as host_id,
          COALESCE(u.name, 'Host') as host_name,
          u.profile_image_url as host_avatar_url,
          g.court_id::text as court_id,
          COALESCE(crt.name, 'Pickle Court') as court_name,
          CASE
            WHEN g.court_id ILIKE '%padel%' OR COALESCE(crt.name, '') ILIKE '%padel%' THEN 'PADEL'
            ELSE 'PICKLEBALL'
          END as sport,
          g.format,
          TO_CHAR(g.match_date, 'YYYY-MM-DD') as match_date,
          TO_CHAR(g.start_time, 'HH24:MI') as start_time,
          TO_CHAR(g.end_time, 'HH24:MI') as end_time,
          CASE
            WHEN g.format = 'Singles' OR g.format = '1v1' THEN 2
            WHEN g.format = 'Doubles' OR g.format = '2v2' THEN 4
            ELSE 4
          END as max_players,
          g.status,
          COALESCE(g.entry_fee, 0.00) as entry_fee,
          COALESCE(
            (SELECT COUNT(*) FROM public.game_players gp WHERE gp.game_id::text = g.id::text AND UPPER(COALESCE(gp.team::text, '')) IN ('TEAM_A', 'A')),
            0
          ) as team_a_joined,
          COALESCE(
            (SELECT COUNT(*) FROM public.game_players gp WHERE gp.game_id::text = g.id::text AND UPPER(COALESCE(gp.team::text, '')) IN ('TEAM_B', 'B')),
            0
          ) as team_b_joined
        FROM public.games g
        LEFT JOIN public.users u ON u.id::text = g.creator_id::text
        LEFT JOIN public.courts crt ON crt.id::text = g.court_id::text
        ${whereClause}
        ORDER BY g.start_time ASC;
      `;

      const res = await dbPool.query(query, values);

      return res.rows.map((row) => {
        const maxPlayers = parseInt(row.max_players, 10) || 4;
        const teamAMax = Math.ceil(maxPlayers / 2);
        const teamBMax = Math.floor(maxPlayers / 2);

        const teamAJoined = parseInt(row.team_a_joined, 10) || 0;
        const teamBJoined = parseInt(row.team_b_joined, 10) || 0;

        const teamASlotsLeft = Math.max(0, teamAMax - teamAJoined);
        const teamBSlotsLeft = Math.max(0, teamBMax - teamBJoined);

        const totalJoinedSlots = teamAJoined + teamBJoined;
        const availableSlots = Math.max(0, maxPlayers - totalJoinedSlots);

        const formatTimeAmPm = (timeStr: string) => {
          if (!timeStr) return "";
          const parts = timeStr.split(":");
          let h = parseInt(parts[0], 10);
          const m = parts[1] || "00";
          const ampm = h >= 12 ? "PM" : "AM";
          h = h % 12;
          if (h === 0) h = 12;
          return `${h}:${m} ${ampm}`;
        };

        const formattedStart = formatTimeAmPm(row.start_time);
        const formattedEnd = formatTimeAmPm(row.end_time);

        return {
          id: row.id,
          title: row.title || "Booked Match",
          hostId: row.host_id || "",
          hostName: row.host_name,
          hostAvatarUrl: row.host_avatar_url || "",
          courtId: row.court_id,
          courtName: row.court_name,
          sport: row.sport,
          format: row.format || "Doubles",
          matchDate: row.match_date,
          startTime: row.start_time,
          endTime: row.end_time,
          formattedTime: `${formattedStart} - ${formattedEnd}`,
          totalMaxSlots: maxPlayers,
          totalJoinedSlots,
          availableSlots,
          teamAMax,
          teamAJoined,
          teamASlotsLeft,
          teamBMax,
          teamBJoined,
          teamBSlotsLeft,
          status: row.status,
          entryFee: parseFloat(row.entry_fee) || 0.0,
        };
      });
    } catch (err) {
      console.error("Error in BookedMatchesService.getBookedMatches:", err);
      return [];
    }
  }
}
