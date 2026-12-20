'use client';

import { useState, useCallback, useEffect, useTransition } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';

import {
  useTicketRealtime,
  type RealtimeTicketRow,
} from '../_hooks/use-ticket-realtime';
import {
  Filter,
  Download,
  MoreVertical,
  Search as SearchIcon,
  Plus,
  ChevronLeft,
  ChevronRight,
  Clock,
  AlertTriangle,
  Mail,
  MessageSquare,
  Globe,
  Phone,
  Bot,
  LayoutGrid,
  ArrowUp,
  ArrowDown,
  ArrowUpDown,
  Loader2,
} from 'lucide-react';
import { formatDistanceToNow } from 'date-fns';

import { Button } from '@kit/ui/button';
import { Input } from '@kit/ui/input';
import { Badge } from '@kit/ui/badge';
import { Avatar, AvatarFallback, AvatarImage } from '@kit/ui/avatar';
import { Checkbox } from '@kit/ui/checkbox';
import { Tabs, TabsList, TabsTrigger } from '@kit/ui/tabs';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@kit/ui/dropdown-menu';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@kit/ui/table';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@kit/ui/select';
import { toast } from 'sonner';

import { setClientPriorityRank } from '~/lib/actions/tickets';

import { TicketFilters } from './ticket-filters';

// ---------------------------------------------------------------------------
// Types
// ---------------------------------------------------------------------------

interface TicketAgent {
  name: string;
  avatar_url: string | null;
}

interface TicketRequester {
  name: string;
  email: string;
}

interface TicketCategory {
  name: string;
}

export interface TicketRow {
  id: string;
  ticket_number: string;
  title: string;
  status: string;
  type: string;
  urgency: string;
  priority: string;
  channel: string;
  sla_due_date: string | null;
  sla_breached: boolean;
  created_at: string;
  organization_id: string | null;
  assigned_agent: TicketAgent | null;
  requester: TicketRequester | null;
  category: TicketCategory | null;
  custom_fields?: Record<string, unknown> | null;
}

interface Filters {
  status: string;
  type: string;
  priority: string;
  category: string;
  agent: string;
  from: string;
  to: string;
}

interface AgentOption {
  id: string;
  name: string;
  email: string;
  avatar_url: string | null;
  role: string;
}

interface TicketListClientProps {
  tickets: TicketRow[];
  totalCount: number;
  currentPage: number;
  pageSize: number;
  currentAgentId: string | null;
  organizationMap?: Record<string, string>;
  agents?: AgentOption[];
  activeTab: string;
  searchQuery: string;
  filters: Filters;
  isClient?: boolean;
}

// ---------------------------------------------------------------------------
// Color helpers (match template exactly)
// ---------------------------------------------------------------------------

const getPriorityColor = (priority: string) => {
  const colors: Record<string, string> = {
    critical: 'bg-red-100 text-red-700 border-red-200',
    high: 'bg-orange-100 text-orange-700 border-orange-200',
    medium: 'bg-yellow-100 text-yellow-700 border-yellow-200',
    low: 'bg-green-100 text-green-700 border-green-200',
  };
  return colors[priority] || 'bg-gray-100 text-gray-700';
};

const getStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    new: 'bg-blue-100 text-blue-700 border-blue-200',
    backlog: 'bg-slate-100 text-slate-700 border-slate-200',
    assigned: 'bg-indigo-100 text-indigo-700 border-indigo-200',
    in_progress: 'bg-purple-100 text-purple-700 border-purple-200',
    pending: 'bg-yellow-100 text-yellow-700 border-yellow-200',
    detenido: 'bg-amber-100 text-amber-800 border-amber-300',
    testing: 'bg-cyan-100 text-cyan-700 border-cyan-200',
    resolved: 'bg-green-100 text-green-700 border-green-200',
    closed: 'bg-gray-100 text-gray-700 border-gray-200',
    cancelled: 'bg-gray-100 text-gray-500 border-gray-200',
  };
  return colors[status] || 'bg-gray-100 text-gray-700';
};

const formatStatusLabel = (status: string) => {
  const labels: Record<string, string> = {
    new: 'New',
    backlog: 'Backlog',
    assigned: 'Assigned',
    in_progress: 'In Progress',
    pending: 'Pending',
    detenido: 'Detenido',
    testing: 'Testing',
    resolved: 'Resolved',
    closed: 'Closed',
    cancelled: 'Cancelled',
  };
  return labels[status] || status;
};

const formatPriorityLabel = (priority: string) => {
  const labels: Record<string, string> = {
    critical: 'Critical',
    high: 'High',
    medium: 'Medium',
    low: 'Low',
  };
  return labels[priority] || priority;
};

const formatTypeLabel = (type: string) => {
  const labels: Record<string, string> = {
    incident: 'Incident',
    request: 'Request',
    warranty: 'Warranty',
    support: 'Support',
    backlog: 'Backlog',
    desarrollo_pendiente: 'Desarrollo Pendiente',
    service_request: 'Service Request',
    question: 'Question',
    problem: 'Problem',
    change: 'Change',
  };
  return labels[type] || type;
};

const getTypeBadgeColor = (type: string) => {
  const colors: Record<string, string> = {
    incident: 'bg-red-50 text-red-600 border-red-200',
    request: 'bg-cyan-50 text-cyan-600 border-cyan-200',
    warranty: 'bg-amber-50 text-amber-600 border-amber-200',
    support: 'bg-blue-50 text-blue-600 border-blue-200',
    backlog: 'bg-violet-50 text-violet-600 border-violet-200',
    desarrollo_pendiente: 'bg-orange-50 text-orange-700 border-orange-300',
    service_request: 'bg-blue-50 text-blue-600 border-blue-200',
    question: 'bg-purple-50 text-purple-600 border-purple-200',
    problem: 'bg-orange-50 text-orange-600 border-orange-200',
    change: 'bg-teal-50 text-teal-600 border-teal-200',
  };
  return colors[type] || 'bg-gray-50 text-gray-600 border-gray-200';
};

// ---------------------------------------------------------------------------
// SLA Indicator
// ---------------------------------------------------------------------------

function SLAIndicator({
  slaDueDate,
  slaBreached,
  status,
}: {
  slaDueDate: string | null;
  slaBreached: boolean;
  status: string;
}) {
  if (status === 'resolved' || status === 'closed') {
    return <span className="text-sm text-gray-400">Resolved</span>;
  }

  if (!slaDueDate) {
    return <span className="text-sm text-gray-400">--</span>;
  }

  if (slaBreached) {
    return (
      <span className="inline-flex items-center gap-1 text-sm font-medium text-red-600">
        <AlertTriangle className="h-3.5 w-3.5" />
        Breached
      </span>
    );
  }

  const now = new Date();
  const due = new Date(slaDueDate);
  const diffMs = due.getTime() - now.getTime();

  if (diffMs <= 0) {
    return (
      <span className="inline-flex items-center gap-1 text-sm font-medium text-red-600">
        <AlertTriangle className="h-3.5 w-3.5" />
        Overdue
      </span>
    );
  }

  const diffMinutes = Math.floor(diffMs / 60000);
  const diffHours = Math.floor(diffMinutes / 60);
  const remainMinutes = diffMinutes % 60;

  let label: string;

  if (diffHours >= 24) {
    const days = Math.floor(diffHours / 24);
    const remainHours = diffHours % 24;
    label = `${days}d ${remainHours}h`;
  } else if (diffHours > 0) {
    label = `${diffHours}h ${remainMinutes}m`;
  } else {
    label = `${diffMinutes}m`;
  }

  // Risk if less than 1 hour
  const isRisk = diffMs < 3600000;

  return (
    <span
      className={`inline-flex items-center gap-1 text-sm font-medium ${
        isRisk ? 'text-orange-600' : 'text-gray-600'
      }`}
    >
      <Clock className="h-3.5 w-3.5" />
      {label}
    </span>
  );
}

// ---------------------------------------------------------------------------
// Channel Icon
// ---------------------------------------------------------------------------

function ChannelIcon({ channel }: { channel: string }) {
  const iconClass = 'h-3.5 w-3.5 text-gray-400';

  switch (channel) {
    case 'email':
      return <Mail className={iconClass} />;
    case 'chat':
      return <MessageSquare className={iconClass} />;
    case 'portal':
      return <Globe className={iconClass} />;
    case 'phone':
      return <Phone className={iconClass} />;
    case 'api':
      return <Bot className={iconClass} />;
    default:
      return <Globe className={iconClass} />;
  }
}

// ---------------------------------------------------------------------------
// Initials helper
// ---------------------------------------------------------------------------

function getInitials(name?: string | null): string {
  if (!name) return '??';
  return name
    .split(' ')
    .filter(Boolean)
    .map((n) => n[0])
    .join('')
    .toUpperCase()
    .slice(0, 2);
}

// ---------------------------------------------------------------------------
// Main Component
// ---------------------------------------------------------------------------

export function TicketListClient({
  tickets,
  totalCount,
  currentPage,
  pageSize,
  currentAgentId,
  organizationMap = {},
  agents = [],
  activeTab,
  searchQuery,
  filters,
  isClient = false,
}: TicketListClientProps) {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [isPending, startTransition] = useTransition();

  const [selectedTickets, setSelectedTickets] = useState<string[]>([]);
  const [search, setSearch] = useState(searchQuery);
  const [showFilters, setShowFilters] = useState(false);

  // ── Realtime state ────────────────────────────────────────────────────
  // Shadow the server-provided list with local state so realtime events
  // can merge in without waiting for a revalidate. The list resets every
  // time the server re-fetches (filters, sort, page changes).
  const [liveTickets, setLiveTickets] = useState<TicketRow[]>(tickets);
  // New tickets that arrived while we're NOT on page 1 — surfaced as a
  // "Hay N tickets nuevos" banner so the user can click through instead
  // of us silently mutating a page that's sorted/paginated by the server.
  const [pendingInsertCount, setPendingInsertCount] = useState(0);

  useEffect(() => {
    setLiveTickets(tickets);
    setPendingInsertCount(0);
  }, [tickets]);

  // Sort state lives in URL params (?sort=…&dir=asc|desc). Click cycles
  // inactive → asc → desc → inactive (back to default server ordering).
  const sortCol = searchParams.get('sort');
  const sortDir = (searchParams.get('dir') === 'desc' ? 'desc' : 'asc') as
    | 'asc'
    | 'desc';

  // Filter tickets client-side for "mine" tab (needs currentAgentId comparison)
  const displayTickets =
    activeTab === 'mine'
      ? liveTickets.filter((t) => t.assigned_agent !== null)
      : liveTickets;

  // ── Realtime match + resolve helpers ─────────────────────────────────
  // `matchesFilters` re-checks every incoming realtime event against the
  // current filter state — needed because an UPDATE might move a ticket
  // out of the user's current filter (e.g. status=new → in_progress).
  // If it no longer matches, we remove it from the visible list.
  const matchesFilters = useCallback(
    (t: RealtimeTicketRow): boolean => {
      if (t.deleted_at !== null) return false;

      const splitCsv = (v: string) =>
        v.split(',').map((s) => s.trim()).filter(Boolean);

      const wantedStatus = splitCsv(filters.status);
      if (wantedStatus.length && !wantedStatus.includes(t.status)) return false;

      const wantedType = splitCsv(filters.type);
      if (wantedType.length && !wantedType.includes(t.type)) return false;

      if (filters.priority && String(t.priority ?? '') !== filters.priority) {
        return false;
      }

      if (filters.category && t.category_id !== filters.category) return false;

      const wantedAgents = splitCsv(filters.agent);
      if (wantedAgents.length) {
        const hasUnassigned = wantedAgents.includes('unassigned');
        const matchesSpecific =
          t.assigned_agent_id !== null &&
          wantedAgents.includes(t.assigned_agent_id);
        const matchesUnassigned =
          hasUnassigned && t.assigned_agent_id === null;
        if (!matchesSpecific && !matchesUnassigned) return false;
      }

      if (filters.from && new Date(t.created_at) < new Date(filters.from)) {
        return false;
      }
      if (filters.to && new Date(t.created_at) > new Date(filters.to)) {
        return false;
      }

      // Tab filters (mirrored from page.tsx query builder)
      if (activeTab === 'mine' && t.assigned_agent_id !== currentAgentId) {
        return false;
      }
      if (activeTab === 'unassigned' && t.assigned_agent_id !== null) {
        return false;
      }
      if (activeTab === 'overdue' && !t.sla_breached) return false;
      if (activeTab === 'critical' && Number(t.priority ?? 0) < 12) return false;

      return true;
    },
    [filters, activeTab, currentAgentId],
  );

  // `resolveTicket` maps a raw realtime row → the nested TicketRow shape
  // the table renders. For UPDATE events we keep the previous row's
  // nested joins (requester/category) when the FK hasn't changed —
  // otherwise a field the user can see (e.g. "Requester: Juan") would
  // flicker to blank until the next server revalidation fills it in.
  const resolveTicket = useCallback(
    (raw: RealtimeTicketRow, prev?: TicketRow): TicketRow => {
      const agentMatch = raw.assigned_agent_id
        ? agents.find((a) => a.id === raw.assigned_agent_id)
        : null;
      const assigned_agent = agentMatch
        ? { name: agentMatch.name, avatar_url: agentMatch.avatar_url }
        : prev?.assigned_agent ?? null;

      return {
        id: raw.id,
        ticket_number: raw.ticket_number,
        title: raw.title,
        status: raw.status,
        type: raw.type,
        urgency: raw.urgency,
        priority: String(raw.priority ?? ''),
        channel: raw.channel ?? '',
        sla_due_date: raw.sla_due_date,
        sla_breached: Boolean(raw.sla_breached),
        created_at: raw.created_at,
        organization_id: raw.organization_id,
        assigned_agent,
        // Keep the previous requester/category — we don't have access to
        // those tables client-side from the raw payload. On INSERT they
        // stay null until the next revalidation refills from the server.
        requester: prev?.requester ?? null,
        category: prev?.category ?? null,
        custom_fields: raw.custom_fields,
      };
    },
    [agents],
  );

  const isFirstPage = currentPage <= 1;

  useTicketRealtime({
    channelKey: 'tickets-list',
    onInsert: (raw) => {
      if (!matchesFilters(raw)) return;
      if (!isFirstPage) {
        setPendingInsertCount((c) => c + 1);
        return;
      }
      setLiveTickets((prev) => {
        if (prev.some((t) => t.id === raw.id)) return prev;
        return [resolveTicket(raw), ...prev];
      });
    },
    onUpdate: (raw) => {
      setLiveTickets((prev) => {
        const idx = prev.findIndex((t) => t.id === raw.id);
        if (!matchesFilters(raw)) {
          return idx >= 0 ? prev.filter((t) => t.id !== raw.id) : prev;
        }
        if (idx === -1) {
          // A ticket that now matches the filter but wasn't on this page
          // before — only surface if we're on page 1 to avoid confusing
          // the server-ordered pagination.
          return isFirstPage ? [resolveTicket(raw), ...prev] : prev;
        }
        const next = [...prev];
        next[idx] = resolveTicket(raw, prev[idx]);
        return next;
      });
    },
  });

  // ---------------------------------------------------------------------------
  // Navigation helpers
  // ---------------------------------------------------------------------------

  const buildUrl = useCallback(
    (overrides: Record<string, string | undefined>) => {
      const params = new URLSearchParams(searchParams.toString());

      Object.entries(overrides).forEach(([key, value]) => {
        if (value === undefined || value === '') {
          params.delete(key);
        } else {
          params.set(key, value);
        }
      });

      return `/home/tickets?${params.toString()}`;
    },
    [searchParams],
  );

  const navigateTo = useCallback(
    (overrides: Record<string, string | undefined>) => {
      startTransition(() => {
        router.push(buildUrl(overrides));
      });
    },
    [router, buildUrl],
  );

  // ---------------------------------------------------------------------------
  // Sort
  // ---------------------------------------------------------------------------

  const handleSortClick = (col: string) => {
    if (sortCol !== col) {
      navigateTo({ sort: col, dir: 'asc', page: undefined });
    } else if (sortDir === 'asc') {
      navigateTo({ sort: col, dir: 'desc', page: undefined });
    } else {
      // Cycling out of desc clears the sort so the list returns to its
      // default "open tickets first" ordering.
      navigateTo({ sort: undefined, dir: undefined, page: undefined });
    }
  };

  const renderSortIcon = (col: string) => {
    if (sortCol !== col) {
      return <ArrowUpDown className="h-3 w-3 opacity-30" />;
    }
    return sortDir === 'asc' ? (
      <ArrowUp className="h-3 w-3" />
    ) : (
      <ArrowDown className="h-3 w-3" />
    );
  };

  const SortHead = ({
    column,
    children,
  }: {
    column: string;
    children: React.ReactNode;
  }) => (
    <button
      type="button"
      onClick={() => handleSortClick(column)}
      className="inline-flex cursor-pointer select-none items-center gap-1 text-left font-medium hover:text-gray-900"
    >
      {children}
      {renderSortIcon(column)}
    </button>
  );

  // ---------------------------------------------------------------------------
  // Tab change
  // ---------------------------------------------------------------------------

  const handleTabChange = (tab: string) => {
    navigateTo({ tab: tab === 'all' ? undefined : tab, page: undefined });
  };

  // ---------------------------------------------------------------------------
  // Search
  // ---------------------------------------------------------------------------

  // Only navigate when the search value actually differs from what's already
  // reflected in the URL. Without this guard, every blur/Enter caused a full
  // server re-render even when nothing changed — visible as a lag spike when
  // the user clicked anywhere outside the input.
  const runSearch = useCallback(
    (value: string) => {
      const next = value.trim();
      if (next === (searchQuery ?? '').trim()) return;
      navigateTo({ search: next || undefined, page: undefined });
    },
    [navigateTo, searchQuery],
  );

  // Debounced auto-search: fires 400ms after the user stops typing. The
  // 2-character minimum mirrors the server-side guard so we don't burn an
  // RPC on a single character.
  useEffect(() => {
    const trimmed = search.trim();
    if (trimmed.length === 1) return; // server ignores 1-char anyway
    const handle = setTimeout(() => runSearch(search), 400);
    return () => clearTimeout(handle);
  }, [search, runSearch]);

  const handleSearch = () => runSearch(search);

  const handleSearchKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'Enter') {
      handleSearch();
    }
  };

  // ---------------------------------------------------------------------------
  // Selection
  // ---------------------------------------------------------------------------

  const toggleTicket = (id: string) => {
    setSelectedTickets((prev) =>
      prev.includes(id) ? prev.filter((t) => t !== id) : [...prev, id],
    );
  };

  const toggleAll = () => {
    setSelectedTickets((prev) =>
      prev.length === displayTickets.length
        ? []
        : displayTickets.map((t) => t.id),
    );
  };

  // ---------------------------------------------------------------------------
  // Pagination
  // ---------------------------------------------------------------------------

  const totalPages = Math.ceil(totalCount / pageSize);
  const rangeStart = (currentPage - 1) * pageSize + 1;
  const rangeEnd = Math.min(currentPage * pageSize, totalCount);

  // ---------------------------------------------------------------------------
  // Render
  // ---------------------------------------------------------------------------

  return (
    <div className="flex h-full flex-col">
      {/* Header */}
      <div className="border-b border-gray-200 bg-white px-6 py-4">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <h1 className="text-2xl font-semibold text-gray-900">Tickets</h1>
            <p className="mt-1 text-sm text-gray-500">
              {totalCount} total tickets
            </p>
          </div>
          <div className="flex items-center gap-2">
            {!isClient && (
              <Link href="/home/workspace">
                <Button variant="outline" size="sm" className="gap-2">
                  <LayoutGrid className="h-4 w-4" />
                  Workspace
                </Button>
              </Link>
            )}
            <Button
              variant="outline"
              size="sm"
              className="gap-2"
              onClick={() => setShowFilters((prev) => !prev)}
            >
              <Filter className="h-4 w-4" />
              Advanced Filters
            </Button>
            <Button
              variant="outline"
              size="sm"
              className="gap-2"
              onClick={() => exportTicketsCsv(tickets)}
            >
              <Download className="h-4 w-4" />
              Export
            </Button>
            <Link href="/home/tickets/new">
              <Button size="sm" className="gap-2">
                <Plus className="h-4 w-4" />
                New Ticket
              </Button>
            </Link>
          </div>
        </div>

        {/* Tabs */}
        <Tabs value={activeTab} onValueChange={handleTabChange}>
          <TabsList>
            <TabsTrigger value="all">All Tickets</TabsTrigger>
            <TabsTrigger value="mine">Assigned to Me</TabsTrigger>
            <TabsTrigger value="unassigned">Unassigned</TabsTrigger>
            <TabsTrigger value="overdue">Overdue</TabsTrigger>
            <TabsTrigger value="critical">Critical</TabsTrigger>
          </TabsList>
        </Tabs>

        {pendingInsertCount > 0 && (
          <button
            type="button"
            onClick={() => navigateTo({ page: undefined })}
            className="mt-3 inline-flex items-center gap-2 rounded-full border border-blue-200 bg-blue-50 px-4 py-1.5 text-sm font-medium text-blue-700 shadow-sm transition hover:bg-blue-100"
          >
            <span className="relative flex h-2 w-2">
              <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-blue-400 opacity-75" />
              <span className="relative inline-flex h-2 w-2 rounded-full bg-blue-500" />
            </span>
            {pendingInsertCount === 1
              ? 'Hay 1 ticket nuevo'
              : `Hay ${pendingInsertCount} tickets nuevos`}
            <span className="text-blue-500">· Ver</span>
          </button>
        )}
      </div>

      {/* Advanced Filters Panel */}
      {showFilters && (
        <TicketFilters
          filters={filters}
          agents={agents}
          onApply={(newFilters) => {
            navigateTo({
              ...newFilters,
              page: undefined,
            });
            setShowFilters(false);
          }}
          onClear={() => {
            navigateTo({
              status: undefined,
              type: undefined,
              priority: undefined,
              category: undefined,
              agent: undefined,
              from: undefined,
              to: undefined,
              page: undefined,
            });
            setShowFilters(false);
          }}
        />
      )}

      {/* Search and Bulk Actions */}
      <div className="border-b border-gray-200 bg-white px-6 py-3">
        <div className="flex items-center gap-3">
          <div className="relative flex-1">
            <SearchIcon className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
            <Input
              placeholder="Search tickets by ID, subject, requester..."
              className="border-gray-200 bg-gray-50 pl-10"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              onKeyDown={handleSearchKeyDown}
              onBlur={handleSearch}
            />
          </div>
          {selectedTickets.length > 0 && (
            <div className="flex items-center gap-2">
              <span className="text-sm text-gray-600">
                {selectedTickets.length} selected
              </span>
              <Button variant="outline" size="sm">
                Assign
              </Button>
              <DropdownMenu>
                <DropdownMenuTrigger asChild>
                  <Button variant="outline" size="sm">
                    Change Status
                  </Button>
                </DropdownMenuTrigger>
                <DropdownMenuContent align="end">
                  <DropdownMenuItem>New</DropdownMenuItem>
                  <DropdownMenuItem>Assigned</DropdownMenuItem>
                  <DropdownMenuItem>In Progress</DropdownMenuItem>
                  <DropdownMenuItem>Pending</DropdownMenuItem>
                  <DropdownMenuItem>Resolved</DropdownMenuItem>
                  <DropdownMenuItem>Closed</DropdownMenuItem>
                </DropdownMenuContent>
              </DropdownMenu>
              <Button variant="outline" size="sm">
                Bulk Actions
              </Button>
            </div>
          )}
        </div>
      </div>

      {/* Table */}
      <div
        className={`relative flex-1 overflow-auto bg-white transition-opacity duration-150 ${
          isPending ? 'pointer-events-none opacity-70' : ''
        }`}
        aria-busy={isPending}
      >
        {/* Loading overlay — shown during search / filter / sort / page
            transitions so the user sees something is happening instead of
            just a dimmed table. The spinner sits over the table content
            with a subtle white veil so the rows underneath still hint at
            what's about to refresh. */}
        {isPending && (
          <div
            className="pointer-events-none sticky top-0 z-20 flex h-0 items-start justify-center"
            role="status"
            aria-live="polite"
          >
            <div className="mt-20 flex items-center gap-2 rounded-full border border-gray-200 bg-white px-4 py-2 text-sm font-medium text-gray-700 shadow-md">
              <Loader2 className="h-4 w-4 animate-spin text-indigo-600" />
              Cargando…
            </div>
          </div>
        )}
        <Table>
          <TableHeader className="sticky top-0 border-b border-gray-200 bg-gray-50">
            <TableRow>
              <TableHead className="w-12">
                <Checkbox
                  checked={
                    displayTickets.length > 0 &&
                    selectedTickets.length === displayTickets.length
                  }
                  onCheckedChange={toggleAll}
                />
              </TableHead>
              <TableHead>
                <SortHead column="ticket_number">Ticket #</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="title">Title</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="type">Type</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="status">Status</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="priority">Priority</SortHead>
              </TableHead>
              <TableHead>Orden Cliente</TableHead>
              <TableHead>Client</TableHead>
              <TableHead>
                <SortHead column="requester">Requester</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="assignee">Assignee</SortHead>
              </TableHead>
              <TableHead>
                <SortHead column="created_at">Created</SortHead>
              </TableHead>
              <TableHead className="w-12"></TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            {displayTickets.length === 0 ? (
              <TableRow>
                <TableCell
                  colSpan={12}
                  className="py-12 text-center text-gray-500"
                >
                  No tickets found.
                </TableCell>
              </TableRow>
            ) : (
              displayTickets.map((ticket) => (
                <TableRow
                  key={ticket.id}
                  className="cursor-pointer hover:bg-gray-50"
                  onClick={() => router.push(`/home/tickets/${ticket.id}`)}
                >
                  {/* Checkbox */}
                  <TableCell onClick={(e) => e.stopPropagation()}>
                    <Checkbox
                      checked={selectedTickets.includes(ticket.id)}
                      onCheckedChange={() => toggleTicket(ticket.id)}
                    />
                  </TableCell>

                  {/* Ticket # */}
                  <TableCell>
                    <Link
                      href={`/home/tickets/${ticket.id}`}
                      prefetch={false}
                      className="inline-flex items-center gap-1.5 text-sm font-medium text-indigo-600 hover:text-indigo-700"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <ChannelIcon channel={ticket.channel} />
                      {ticket.ticket_number}
                    </Link>
                  </TableCell>

                  {/* Title */}
                  <TableCell>
                    <Link
                      href={`/home/tickets/${ticket.id}`}
                      prefetch={false}
                      className="block max-w-md"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <span className="line-clamp-1 text-sm text-gray-900">
                        {ticket.title}
                      </span>
                    </Link>
                  </TableCell>

                  {/* Type Badge */}
                  <TableCell>
                    <Badge
                      className={`text-xs border ${getTypeBadgeColor(ticket.type)}`}
                    >
                      {formatTypeLabel(ticket.type)}
                    </Badge>
                  </TableCell>

                  {/* Status Badge */}
                  <TableCell>
                    <Badge
                      className={`text-xs border ${getStatusColor(ticket.status)}`}
                    >
                      {formatStatusLabel(ticket.status)}
                    </Badge>
                  </TableCell>

                  {/* Priority Badge */}
                  <TableCell>
                    <Badge
                      className={`text-xs border ${getPriorityColor(ticket.priority)}`}
                    >
                      {formatPriorityLabel(ticket.priority)}
                    </Badge>
                  </TableCell>

                  {/* Client priority rank — inline editable for everyone
                      (clients AND TDX agents can set/update it from the
                      list). The server action enforces per-type uniqueness. */}
                  <TableCell onClick={(e) => e.stopPropagation()}>
                    <ClientRankCell
                      ticketId={ticket.id}
                      rawRank={(ticket.custom_fields ?? {})[
                        'client_rank' as keyof typeof ticket.custom_fields
                      ]}
                      editable={true}
                    />
                  </TableCell>

                  {/* Client (Organization) */}
                  <TableCell>
                    <span className="text-sm text-gray-700">
                      {ticket.organization_id
                        ? organizationMap[ticket.organization_id] ?? '--'
                        : '--'}
                    </span>
                  </TableCell>

                  {/* Requester */}
                  <TableCell>
                    {ticket.requester ? (
                      <div className="flex items-center gap-2">
                        <Avatar className="h-6 w-6">
                          <AvatarFallback className="text-xs">
                            {getInitials(ticket.requester.name)}
                          </AvatarFallback>
                        </Avatar>
                        <span className="text-sm text-gray-900">
                          {ticket.requester.name}
                        </span>
                      </div>
                    ) : (
                      <span className="text-sm text-gray-400">--</span>
                    )}
                  </TableCell>

                  {/* Assignee */}
                  <TableCell>
                    {ticket.assigned_agent ? (
                      <div className="flex items-center gap-2">
                        <Avatar className="h-6 w-6">
                          {ticket.assigned_agent.avatar_url ? (
                            <AvatarImage
                              src={ticket.assigned_agent.avatar_url}
                              alt={ticket.assigned_agent.name}
                            />
                          ) : null}
                          <AvatarFallback className="text-xs">
                            {getInitials(ticket.assigned_agent.name)}
                          </AvatarFallback>
                        </Avatar>
                        <span className="text-sm text-gray-900">
                          {ticket.assigned_agent.name}
                        </span>
                      </div>
                    ) : (
                      <span className="text-sm text-gray-400">Unassigned</span>
                    )}
                  </TableCell>

                  {/* Created (relative time) */}
                  <TableCell>
                    <span className="text-sm text-gray-600">
                      {formatDistanceToNow(new Date(ticket.created_at), {
                        addSuffix: true,
                      })}
                    </span>
                  </TableCell>

                  {/* Actions Menu */}
                  <TableCell onClick={(e) => e.stopPropagation()}>
                    <DropdownMenu>
                      <DropdownMenuTrigger asChild>
                        <Button variant="ghost" size="icon">
                          <MoreVertical className="h-4 w-4" />
                        </Button>
                      </DropdownMenuTrigger>
                      <DropdownMenuContent align="end">
                        <DropdownMenuItem asChild>
                          <Link href={`/home/tickets/${ticket.id}`} prefetch={false}>View</Link>
                        </DropdownMenuItem>
                        <DropdownMenuItem>Assign</DropdownMenuItem>
                        <DropdownMenuItem>Change Priority</DropdownMenuItem>
                        <DropdownMenuItem>Merge</DropdownMenuItem>
                        <DropdownMenuItem className="text-red-600">
                          Delete
                        </DropdownMenuItem>
                      </DropdownMenuContent>
                    </DropdownMenu>
                  </TableCell>
                </TableRow>
              ))
            )}
          </TableBody>
        </Table>
      </div>

      {/* Pagination */}
      {totalCount > 0 && (
        <div className="flex items-center justify-between border-t border-gray-200 bg-white px-6 py-3">
          <p className="text-sm text-gray-600">
            Showing {rangeStart} to {rangeEnd} of {totalCount} tickets
          </p>
          <div className="flex items-center gap-2">
            <Button
              variant="outline"
              size="sm"
              disabled={currentPage <= 1 || isPending}
              onClick={() =>
                navigateTo({ page: String(currentPage - 1) })
              }
              className="gap-1"
            >
              <ChevronLeft className="h-4 w-4" />
              Previous
            </Button>
            <span className="text-sm text-gray-600">
              Page {currentPage} of {totalPages}
            </span>
            <Button
              variant="outline"
              size="sm"
              disabled={currentPage >= totalPages || isPending}
              onClick={() =>
                navigateTo({ page: String(currentPage + 1) })
              }
              className="gap-1"
            >
              Next
              <ChevronRight className="h-4 w-4" />
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}

function exportTicketsCsv(rows: TicketRow[]): void {
  const headers = [
    'ticket_number',
    'title',
    'status',
    'type',
    'urgency',
    'priority',
    'client_rank',
    'channel',
    'category',
    'organization_id',
    'requester_name',
    'requester_email',
    'assignee',
    'sla_due_date',
    'sla_breached',
    'created_at',
  ];
  const esc = (v: unknown): string => {
    const s = v == null ? '' : String(v);
    if (s.includes(',') || s.includes('"') || s.includes('\n')) {
      return `"${s.replace(/"/g, '""')}"`;
    }
    return s;
  };
  const body = rows.map((r) => {
    const raw = (r.custom_fields ?? {})[
      'client_rank' as keyof typeof r.custom_fields
    ];
    const clientRank =
      typeof raw === 'number'
        ? raw
        : typeof raw === 'string' && raw !== ''
          ? raw
          : '';
    return [
      r.ticket_number,
      r.title,
      r.status,
      r.type,
      r.urgency,
      r.priority,
      clientRank,
      r.channel,
      r.category?.name ?? '',
      r.organization_id ?? '',
      r.requester?.name ?? '',
      r.requester?.email ?? '',
      r.assigned_agent?.name ?? '',
      r.sla_due_date ?? '',
      r.sla_breached ? 'yes' : 'no',
      r.created_at,
    ]
      .map(esc)
      .join(',');
  });
  const csv = [headers.join(','), ...body].join('\r\n');
  const blob = new Blob(['\uFEFF' + csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  const ts = new Date().toISOString().slice(0, 10);
  a.href = url;
  a.download = `tickets-${ts}.csv`;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

// ---------------------------------------------------------------------------
// Inline-editable "Orden Cliente" cell
// ---------------------------------------------------------------------------

interface ClientRankCellProps {
  ticketId: string;
  /** Raw value as stored in custom_fields — can be number, string, or undefined. */
  rawRank: unknown;
  /** Only clients can edit; TDX agents see the badge read-only. */
  editable: boolean;
}

function ClientRankCell({ ticketId, rawRank, editable }: ClientRankCellProps) {
  const initial =
    typeof rawRank === 'number'
      ? rawRank
      : typeof rawRank === 'string' && rawRank !== ''
        ? Number(rawRank)
        : null;
  const safeInitial = initial === null || Number.isNaN(initial) ? null : initial;

  const [rank, setRank] = useState<number | null>(safeInitial);
  const [isPending, startTransition] = useTransition();

  // Read-only badge for TDX agents (the old behavior).
  if (!editable) {
    if (rank === null) {
      return <span className="text-xs text-muted-foreground">--</span>;
    }
    return (
      <Badge className="border border-indigo-200 bg-indigo-50 text-indigo-700">
        #{rank}
      </Badge>
    );
  }

  const handleChange = (value: string) => {
    const next = value === 'none' ? null : Number(value);
    if (next !== null && Number.isNaN(next)) return;
    const previous = rank;
    setRank(next); // optimistic
    startTransition(async () => {
      const result = await setClientPriorityRank(ticketId, next);
      if (result.error) {
        setRank(previous); // rollback
        toast.error(result.error);
      } else {
        toast.success(
          next === null ? 'Orden eliminado' : `Orden #${next} asignado`,
        );
      }
    });
  };

  return (
    <Select
      value={rank === null ? 'none' : String(rank)}
      onValueChange={handleChange}
      disabled={isPending}
    >
      <SelectTrigger
        className={`h-7 w-[84px] px-2 text-xs ${
          rank === null
            ? 'border-dashed border-gray-200 text-muted-foreground'
            : 'border-indigo-200 bg-indigo-50 text-indigo-700'
        }`}
        onClick={(e) => e.stopPropagation()}
      >
        <SelectValue placeholder="--">
          {rank === null ? '--' : `#${rank}`}
        </SelectValue>
      </SelectTrigger>
      <SelectContent className="max-h-72">
        <SelectItem value="none">Sin orden</SelectItem>
        {Array.from({ length: 50 }, (_, i) => i + 1).map((n) => (
          <SelectItem key={n} value={String(n)}>
            #{n}
          </SelectItem>
        ))}
      </SelectContent>
    </Select>
  );
}
