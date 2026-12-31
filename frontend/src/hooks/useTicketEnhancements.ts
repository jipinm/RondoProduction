/**
 * Custom hooks for ticket enhancements (markup pricing & hospitality)
 */

import { useState, useEffect, useRef } from 'react';
import {
  getEventMarkups,
  getTicketMarkup,
  getActiveHospitalities,
  getEventHospitalities,
  getTicketHospitalities,
  getEventEffectiveMarkups,
  getContextMarkup,
  type TicketMarkup,
  type EffectiveMarkup,
  type HospitalityService,
  type TicketHospitality,
  type EventHospitalitiesResponse,
} from '../services/ticketEnhancementsService';

// ============================================================================
// useEventMarkups - Get markup pricing for an event
// ============================================================================

export interface UseEventMarkupsResult {
  markups: TicketMarkup[];
  markupsByTicket: Map<string, TicketMarkup>;
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

export const useEventMarkups = (eventId: string | undefined): UseEventMarkupsResult => {
  const [markups, setMarkups] = useState<TicketMarkup[]>([]);
  const [markupsByTicket, setMarkupsByTicket] = useState<Map<string, TicketMarkup>>(new Map());
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchMarkups = async () => {
    if (!eventId) {
      setMarkups([]);
      setMarkupsByTicket(new Map());
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const data = await getEventMarkups(eventId);
      setMarkups(data);

      // Create lookup map for easy access by ticket_id
      const map = new Map<string, TicketMarkup>();
      data.forEach(markup => {
        map.set(markup.ticket_id, markup);
      });
      setMarkupsByTicket(map);
    } catch (err: any) {
      console.error('Failed to fetch event markups:', err);
      setError(err.message || 'Failed to load markup pricing');
      setMarkups([]);
      setMarkupsByTicket(new Map());
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchMarkups();
  }, [eventId]);

  return {
    markups,
    markupsByTicket,
    loading,
    error,
    refetch: fetchMarkups,
  };
};

// ============================================================================
// useEventEffectiveMarkups - Get hierarchically-resolved markup for an event
// ============================================================================

export interface UseEventEffectiveMarkupsResult {
  /** True once the markups for the current event and tickets have loaded successfully */
  ready: boolean;
  effectiveMarkups: Record<string, EffectiveMarkup | null>;
  effectiveMarkupsByTicket: Map<string, EffectiveMarkup>;
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

/**
 * Hook to fetch hierarchically-resolved effective markups for all tickets in an event.
 * Uses the markup resolution priority: legacy ticket > ticket rule > event > team > tournament > sport.
 * 
 * @param eventId - XS2Event Event ID
 * @param sportType - Sport type slug from event details (e.g., 'soccer')
 * @param ticketIds - Array of ticket IDs to resolve
 * @param tournamentId - Optional tournament ID from event details
 * @param teamId - Optional team ID (typically home team) from event details
 */
export const useEventEffectiveMarkups = (
  eventId: string | undefined,
  sportType: string | undefined,
  ticketIds: string[],
  tournamentId?: string,
  teamId?: string
): UseEventEffectiveMarkupsResult => {
  const [effectiveMarkups, setEffectiveMarkups] = useState<Record<string, EffectiveMarkup | null>>({});
  const [effectiveMarkupsByTicket, setEffectiveMarkupsByTicket] = useState<Map<string, EffectiveMarkup>>(new Map());
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  // Which request the markups in state belong to. `ready` is false until it matches the
  // current one, so there is no gap in which a price without its markup looks final.
  const [loadedKey, setLoadedKey] = useState<string | null>(null);
  const requestKey = [eventId, sportType, tournamentId, teamId, ...ticketIds].join('|');
  const latestKey = useRef(requestKey);
  latestKey.current = requestKey;

  const fetchEffectiveMarkups = async () => {
    if (!eventId || !sportType || ticketIds.length === 0) {
      setEffectiveMarkups({});
      setEffectiveMarkupsByTicket(new Map());
      setError(null);
      setLoadedKey(requestKey);
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const data = await getEventEffectiveMarkups(
        eventId,
        sportType,
        ticketIds,
        tournamentId,
        teamId
      );
      if (latestKey.current !== requestKey) return;
      setEffectiveMarkups(data);

      // Create lookup map for easy access by ticket_id (only non-null entries)
      const map = new Map<string, EffectiveMarkup>();
      Object.entries(data).forEach(([ticketId, markup]) => {
        if (markup) {
          map.set(ticketId, markup);
        }
      });
      setEffectiveMarkupsByTicket(map);
      setLoadedKey(requestKey);
    } catch (err: any) {
      if (latestKey.current !== requestKey) return;
      console.error('Failed to fetch effective markups:', err);
      setError(err.message || 'Failed to load markup pricing');
      setEffectiveMarkups({});
      setEffectiveMarkupsByTicket(new Map());
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchEffectiveMarkups();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [requestKey]);

  return {
    ready: loadedKey === requestKey,
    effectiveMarkups,
    effectiveMarkupsByTicket,
    loading,
    error,
    refetch: fetchEffectiveMarkups,
  };
};

// ============================================================================
// useTicketMarkup - Get markup pricing for a specific ticket
// ============================================================================

export interface UseTicketMarkupResult {
  markup: TicketMarkup | null;
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

export const useTicketMarkup = (ticketId: string | undefined): UseTicketMarkupResult => {
  const [markup, setMarkup] = useState<TicketMarkup | null>(null);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchMarkup = async () => {
    if (!ticketId) {
      setMarkup(null);
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const data = await getTicketMarkup(ticketId);
      setMarkup(data);
    } catch (err: any) {
      console.error('Failed to fetch ticket markup:', err);
      setError(err.message || 'Failed to load markup pricing');
      setMarkup(null);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchMarkup();
  }, [ticketId]);

  return {
    markup,
    loading,
    error,
    refetch: fetchMarkup,
  };
};

// ============================================================================
// useActiveHospitalities - Get all active hospitality services
// ============================================================================

export interface UseActiveHospitalitiesResult {
  hospitalities: HospitalityService[];
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

export const useActiveHospitalities = (): UseActiveHospitalitiesResult => {
  const [hospitalities, setHospitalities] = useState<HospitalityService[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchHospitalities = async () => {
    setLoading(true);
    setError(null);

    try {
      const data = await getActiveHospitalities();
      setHospitalities(data);
    } catch (err: any) {
      console.error('Failed to fetch hospitalities:', err);
      setError(err.message || 'Failed to load hospitality services');
      setHospitalities([]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchHospitalities();
  }, []);

  return {
    hospitalities,
    loading,
    error,
    refetch: fetchHospitalities,
  };
};

// ============================================================================
// useEventHospitalities - Get hospitality services for an event
// ============================================================================

export interface UseEventHospitalitiesResult {
  eventHospitalities: EventHospitalitiesResponse;
  hospitalitiesByTicket: Map<string, TicketHospitality[]>;
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

export const useEventHospitalities = (
  eventId: string | undefined
): UseEventHospitalitiesResult => {
  const [eventHospitalities, setEventHospitalities] = useState<EventHospitalitiesResponse>({
    event_id: '',
    hospitalities: [],
    grouped_by_ticket: {},
  });
  const [hospitalitiesByTicket, setHospitalitiesByTicket] = useState<Map<string, TicketHospitality[]>>(new Map());
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchEventHospitalities = async () => {
    if (!eventId) {
      setEventHospitalities({
        event_id: '',
        hospitalities: [],
        grouped_by_ticket: {},
      });
      setHospitalitiesByTicket(new Map());
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const data = await getEventHospitalities(eventId);
      setEventHospitalities(data);

      // Create lookup map for easy access by ticket_id
      const map = new Map<string, TicketHospitality[]>();
      Object.entries(data.grouped_by_ticket).forEach(([ticketId, hospitalities]) => {
        map.set(ticketId, hospitalities);
      });
      setHospitalitiesByTicket(map);
    } catch (err: any) {
      console.error('Failed to fetch event hospitalities:', err);
      setError(err.message || 'Failed to load hospitality services');
      setEventHospitalities({
        event_id: eventId,
        hospitalities: [],
        grouped_by_ticket: {},
      });
      setHospitalitiesByTicket(new Map());
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchEventHospitalities();
  }, [eventId]);

  return {
    eventHospitalities,
    hospitalitiesByTicket,
    loading,
    error,
    refetch: fetchEventHospitalities,
  };
};

// ============================================================================
// useTicketHospitalities - Get hospitality services for a specific ticket
// ============================================================================

export interface UseTicketHospitalitiesResult {
  ticketHospitalities: TicketHospitality[];
  loading: boolean;
  error: string | null;
  refetch: () => Promise<void>;
}

export const useTicketHospitalities = (
  eventId: string | undefined,
  ticketId: string | undefined
): UseTicketHospitalitiesResult => {
  const [ticketHospitalities, setTicketHospitalities] = useState<TicketHospitality[]>([]);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchTicketHospitalities = async () => {
    if (!eventId || !ticketId) {
      setTicketHospitalities([]);
      return;
    }

    setLoading(true);
    setError(null);

    try {
      const data = await getTicketHospitalities(eventId, ticketId);
      setTicketHospitalities(data);
    } catch (err: any) {
      console.error('Failed to fetch ticket hospitalities:', err);
      setError(err.message || 'Failed to load hospitality services');
      setTicketHospitalities([]);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTicketHospitalities();
  }, [eventId, ticketId]);

  return {
    ticketHospitalities,
    loading,
    error,
    refetch: fetchTicketHospitalities,
  };
};

// ============================================================================
// useEventsListMarkup - Batch-resolve context markup for the Events listing page
// ============================================================================

export interface EventListEntry {
  event_id: string;
  sport_type?: string;
  tournament_id?: string;
  hometeam_id?: string;
}

/**
 * For the Events listing page: resolves the applicable markup rule
 * (team > tournament > sport) for each event and returns a Map keyed by event_id.
 * De-duplicates API calls so the same (sport/tournament/team) context is only
 * fetched once even if many events share it.
 */
export const useEventsListMarkup = (
  events: EventListEntry[]
): { markupsByEvent: Map<string, EffectiveMarkup>; loading: boolean } => {
  const [markupsByEvent, setMarkupsByEvent] = useState<Map<string, EffectiveMarkup>>(new Map());
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    if (!events.length) {
      setMarkupsByEvent(new Map());
      setLoading(false);
      return;
    }

    let cancelled = false;

    const fetchAll = async () => {
      setLoading(true);

      // Build unique context keys to avoid duplicate API calls
      const contextCache = new Map<string, EffectiveMarkup | null>();
      const contextToEvents = new Map<string, string[]>(); // contextKey -> event_ids

      for (const ev of events) {
        const sportType = ev.sport_type || 'soccer';
        const key = `${sportType}|${ev.tournament_id ?? ''}|${ev.hometeam_id ?? ''}`;
        if (!contextToEvents.has(key)) contextToEvents.set(key, []);
        contextToEvents.get(key)!.push(ev.event_id);
      }

      // Fetch each unique context in parallel
      await Promise.all(
        Array.from(contextToEvents.keys()).map(async (key) => {
          const [sportType, tournamentId, teamId] = key.split('|');
          const markup = await getContextMarkup(
            sportType,
            tournamentId || undefined,
            teamId || undefined
          );
          contextCache.set(key, markup);
        })
      );

      if (cancelled) return;

      // Build event_id -> markup map
      const result = new Map<string, EffectiveMarkup>();
      for (const ev of events) {
        const sportType = ev.sport_type || 'soccer';
        const key = `${sportType}|${ev.tournament_id ?? ''}|${ev.hometeam_id ?? ''}`;
        const markup = contextCache.get(key);
        if (markup) result.set(ev.event_id, markup);
      }

      setMarkupsByEvent(result);
      setLoading(false);
    };

    fetchAll();
    return () => { cancelled = true; };
  }, [events]);

  return { markupsByEvent, loading };
};
