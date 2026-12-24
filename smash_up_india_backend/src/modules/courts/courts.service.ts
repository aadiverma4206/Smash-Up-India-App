import { dbPool } from "../../config/db.config.js";
import { calculateCourtPrice } from "../../utils/pricing.js";
import { ApiError } from "../../utils/apiResponse.js";

export class CourtsService {
  static async getClubs(city?: string) {
    const query = city
      ? `SELECT * FROM public.clubs WHERE status = 'ACTIVE' AND city = $1 ORDER BY name ASC;`
      : `SELECT * FROM public.clubs WHERE status = 'ACTIVE' ORDER BY name ASC;`;
    const res = await dbPool.query(query, city ? [city] : []);
    return res.rows;
  }

  static async getCourts(clubId?: string) {
    let query = `SELECT crt.*, COALESCE(clb.name, 'Smash Up India') as club_name, COALESCE(clb.city, 'Raipur') as city FROM public.courts crt LEFT JOIN public.clubs clb ON clb.id = crt.club_id WHERE 1=1`;
    const params: any[] = [];
    if (
      clubId &&
      clubId.trim().length > 0 &&
      clubId !== "undefined" &&
      clubId !== "null"
    ) {
      params.push(clubId);
      query += ` AND (crt.club_id = $1 OR crt.club_id = 'smash_up_india_club')`;
    }
    query += ` ORDER BY
      CASE
        WHEN crt.id = 'pickle_court_1' THEN 1
        WHEN crt.id = 'pickle_court_2' THEN 2
        WHEN crt.id = 'pickle_court_3' THEN 3
        WHEN crt.id = 'padel_court_1' THEN 4
        ELSE 5
      END,
      crt.name ASC;`;

    try {
      const res = await dbPool.query(query, params);
      if (res.rows && res.rows.length > 0) {
        return res.rows.map((row) => ({
          id: row.id,
          clubId: row.club_id || "smash_up_india_club",
          clubName: row.club_name || "Smash Up India",
          name: row.name || "Court Pitch",
          surfaceType: (row.surface_type || row.surface || "Court").replace(/3G Turf|3G Court|Turf/gi, "Court"),
          basePricePerHour: Number(
            row.base_price || row.base_price_per_hour || 1200.0,
          ),
          status: (row.status || "AVAILABLE").toUpperCase(),
          city: row.city || "Raipur",
          address: row.address || "VIP Road, Raipur",
          images: row.images || [],
        }));
      }
    } catch (_) {}

    return [
      {
        id: "pickle_court_1",
        clubId: "smash_up_india_club",
        clubName: "Smash Up India",
        name: "Court 1",
        surfaceType: "Court",
        basePricePerHour: 1200.0,
        status: "AVAILABLE",
        city: "Raipur",
        address: "VIP Road, Raipur",
        images: [],
      },
      {
        id: "pickle_court_2",
        clubId: "smash_up_india_club",
        clubName: "Smash Up India",
        name: "Court 2",
        surfaceType: "Court",
 basePricePerHour: 1200.0,
        status: "AVAILABLE",
        city: "Raipur",
        address: "VIP Road, Raipur",
        images: [],
      },
      {
        id: "pickle_court_3",
        clubId: "smash_up_india_club",
        clubName: "Smash Up India",
        name: "Court 3",
        surfaceType: "Court",
        basePricePerHour: 1200.0,
        status: "AVAILABLE",
        city: "Raipur",
        address: "VIP Road, Raipur",
        images: [],
      },
      {
        id: "padel_court_1",
        clubId: "smash_up_india_club",
        clubName: "Smash Up India",
        name: "Padel Court 1",
        surfaceType: "Court",
        basePricePerHour: 1200.0,
        status: "AVAILABLE",
        city: "Raipur",
        address: "VIP Road, Raipur",
        images: [],
      },
    ];
  }

  static async getCourtById(courtId: string) {
    const res = await dbPool.query(
      `SELECT crt.*, clb.name as club_name, clb.address, clb.city
       FROM public.courts crt
       JOIN public.clubs clb ON clb.id = crt.club_id
       WHERE crt.id = $1;`,
      [courtId],
    );
    if (res.rows.length === 0)
      throw new ApiError(404, "Court pitch not found", "COURT_NOT_FOUND");
    return res.rows[0];
  }

  static normalizeCourtId(courtId?: string): string {
    if (!courtId) return "pickle_court_1";
    const lower = courtId.toString().toLowerCase().trim();
    if (!lower) return "pickle_court_1";
    if (lower.includes("padel")) return "padel_court_1";
    if (
      lower === "pickle_court_3" ||
      lower === "court_3" ||
      lower === "court 3" ||
      lower.includes("3")
    ) {
      return "pickle_court_3";
    }
    if (
      lower === "pickle_court_2" ||
      lower === "court_2" ||
      lower === "court 2" ||
      lower.includes("2")
    ) {
      return "pickle_court_2";
    }
    if (
      lower === "pickle_court_1" ||
      lower === "court_1" ||
      lower === "court 1" ||
      lower.includes("1")
    ) {
      return "pickle_court_1";
    }
    return lower;
  }

  static getCourtDisplayName(courtId?: string): string {
    const normalized = this.normalizeCourtId(courtId);
    switch (normalized) {
      case "padel_court_1":
        return "Padel Court 1";
      case "pickle_court_3":
        return "Court 3";
      case "pickle_court_2":
        return "Court 2";
      case "pickle_court_1":
      default:
        return "Court 1";
    }
  }

  static async checkAvailability(courtId: string, bookingDate: string) {
    const normalizedCourtId = this.normalizeCourtId(courtId);

    const query = `
      SELECT 
        id, 
        start_time, 
        end_time, 
        'CONFIRMED' as status, 
        'Court Booking' as title,
        'BOOKING' as source
      FROM public.court_bookings
      WHERE court_id = $1 AND booking_date = $2 AND status = 'CONFIRMED'
      
      UNION ALL
      
      SELECT 
        id, 
        start_time, 
        end_time, 
        status::text, 
        title,
        'GAME' as source
      FROM public.games
      WHERE court_id = $1 AND match_date = $2 
        AND status <> 'CANCELLED' 
        AND approval_status <> 'REJECTED'
        
      ORDER BY start_time ASC;
    `;

    const res = await dbPool.query(query, [normalizedCourtId, bookingDate]);
    return res.rows.map((row) => ({
      id: row.id,
      courtId: normalizedCourtId,
      bookingDate,
      startTime:
        typeof row.start_time === "string"
          ? row.start_time.slice(0, 5)
          : row.start_time,
      endTime:
        typeof row.end_time === "string"
          ? row.end_time.slice(0, 5)
          : row.end_time,
      status: row.status,
      title: row.title,
      source: row.source,
    }));
  }

  static async checkCourtOverlap(
    courtId: string,
    date: string,
    startTime: string,
    endTime: string,
    excludeGameId?: string,
    excludeBookingId?: string,
  ): Promise<{ hasOverlap: boolean; conflict?: any }> {
    const normalizedCourtId = this.normalizeCourtId(courtId);

    // 1. Check in games
    const gameQuery = `
      SELECT id, title, start_time, end_time, 'GAME' as source
      FROM public.games
      WHERE court_id = $1 AND match_date = $2 
        AND status <> 'CANCELLED' AND approval_status <> 'REJECTED'
        AND ($5::text IS NULL OR id <> $5)
        AND (start_time < $4::time AND end_time > $3::time)
      LIMIT 1;
    `;
    const gameRes = await dbPool.query(gameQuery, [
      normalizedCourtId,
      date,
      startTime,
      endTime,
      excludeGameId || null,
    ]);

    if (gameRes.rows.length > 0) {
      const c = gameRes.rows[0];
      return {
        hasOverlap: true,
        conflict: {
          id: c.id,
          title: c.title,
          startTime:
            typeof c.start_time === "string"
              ? c.start_time.slice(0, 5)
              : c.start_time,
          endTime:
            typeof c.end_time === "string"
              ? c.end_time.slice(0, 5)
              : c.end_time,
          source: c.source,
        },
      };
    }

    // 2. Check in court_bookings
    const bookingQuery = `
      SELECT id, 'Court Booking' as title, start_time, end_time, 'BOOKING' as source
      FROM public.court_bookings
      WHERE court_id = $1 AND booking_date = $2 
        AND status = 'CONFIRMED'
        AND ($5::text IS NULL OR id <> $5)
        AND (start_time < $4::time AND end_time > $3::time)
      LIMIT 1;
    `;
    const bookingRes = await dbPool.query(bookingQuery, [
      normalizedCourtId,
      date,
      startTime,
      endTime,
      excludeBookingId || null,
    ]);

    if (bookingRes.rows.length > 0) {
      const c = bookingRes.rows[0];
      return {
        hasOverlap: true,
        conflict: {
          id: c.id,
          title: c.title,
          startTime:
            typeof c.start_time === "string"
              ? c.start_time.slice(0, 5)
              : c.start_time,
          endTime:
            typeof c.end_time === "string"
              ? c.end_time.slice(0, 5)
              : c.end_time,
          source: c.source,
        },
      };
    }

    return { hasOverlap: false };
  }

  static async calculateQuote(
    courtId: string,
    bookingDate: string,
    startTime: string,
  ) {
    const court = await this.getCourtById(courtId);
    const dateObj = new Date(bookingDate);
    const dayOfWeek = dateObj.getDay();
    const isWeekend = dayOfWeek === 0 || dayOfWeek === 6;

    const startHour = Number(startTime.split(":")[0]);
    const isPeak = startHour >= 17 && startHour < 21;

    const baseAmount = calculateCourtPrice(
      court.base_price,
      isWeekend,
      isPeak,
      court.peak_multiplier,
      court.weekend_multiplier,
    );

    const gstAmount = Math.round(baseAmount * 0.18 * 100) / 100;
    const platformFee = 50.0;
    const totalAmount =
      Math.round((baseAmount + gstAmount + platformFee) * 100) / 100;

    return {
      courtId,
      bookingDate,
      startTime,
      baseAmount,
      isWeekend,
      isPeak,
      gstAmount,
      platformFee,
      totalAmount,
    };
  }
}
