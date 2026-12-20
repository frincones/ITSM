'use client';

import { useState, useEffect, useTransition } from 'react';
import { useRouter, useSearchParams, usePathname } from 'next/navigation';
import { Building2, Check, ChevronsUpDown } from 'lucide-react';

import { Button } from '@kit/ui/button';
import { Badge } from '@kit/ui/badge';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from '@kit/ui/dropdown-menu';
import { getSupabaseBrowserClient } from '@kit/supabase/browser-client';

/* -------------------------------------------------------------------------- */
/*  Types                                                                      */
/* -------------------------------------------------------------------------- */

interface OrgOption {
  id: string;
  name: string;
  slug: string;
  ticket_count: number;
}

/* -------------------------------------------------------------------------- */
/*  Component                                                                  */
/* -------------------------------------------------------------------------- */

export function OrgSelector() {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();
  const [isPending, startTransition] = useTransition();

  const [organizations, setOrganizations] = useState<OrgOption[]>([]);
  const [loading, setLoading] = useState(true);

  const currentOrgId = searchParams.get('org') ?? null;

  const currentOrg = organizations.find((o) => o.id === currentOrgId);
  const displayLabel = currentOrg ? currentOrg.name : 'All Organizations';

  // True when the user is an org_user (no agent record). These users
  // belong to exactly one organization and cannot switch between orgs.
  const [isOrgUser, setIsOrgUser] = useState(false);

  /* Fetch organizations on mount */
  useEffect(() => {
    const fetchOrgs = async () => {
      // One request (get_org_selector, migration 00091) instead of
      // auth.getUser() + agents + org links + organizations + one COUNT per
      // organization, which ran on every screen because this lives in the
      // topbar. Same rules, evaluated in SQL under the caller's RLS:
      //  - clients (no agent row, or readonly) get their own org(s), count 0
      //  - staff get their tenant's active orgs (restricted to their
      //    agent_organizations links if they have any), with ticket counts.
      const supabase = getSupabaseBrowserClient();
      // Not in the generated Database types yet (added in 00091).
      const rpc = supabase.rpc.bind(supabase) as unknown as (
        fn: string,
      ) => Promise<{ data: unknown; error: { message: string } | null }>;
      const { data, error } = await rpc('get_org_selector');

      if (error || !data) {
        setLoading(false);
        return;
      }

      const result = data as { is_client: boolean; orgs: OrgOption[] };
      const orgs = result.orgs ?? [];

      if (result.is_client) {
        if (orgs.length > 0) {
          setOrganizations(orgs);
          // Lock the badge only when the user has exactly one org —
          // multi-org clients still need a switcher.
          setIsOrgUser(orgs.length === 1);
        }
        setLoading(false);
        return;
      }

      setOrganizations(orgs);
      setLoading(false);
    };

    fetchOrgs();
  }, []);

  const handleSelect = (orgId: string | null) => {
    const params = new URLSearchParams(searchParams.toString());
    if (orgId) {
      params.set('org', orgId);
    } else {
      params.delete('org');
    }
    const newUrl = params.toString()
      ? `${pathname}?${params.toString()}`
      : pathname;
    startTransition(() => router.push(newUrl));
  };

  if (loading || organizations.length === 0) {
    return null;
  }

  // Org users: render a static badge with their org name — no dropdown.
  if (isOrgUser) {
    const only = organizations[0]!;
    return (
      <div className="inline-flex items-center gap-2 rounded-md border border-border bg-background px-3 py-1.5 text-sm">
        <Building2 className="h-4 w-4 text-muted-foreground" />
        <span className="max-w-[160px] truncate font-medium">{only.name}</span>
      </div>
    );
  }

  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <Button
          variant="outline"
          size="sm"
          className="gap-2"
          disabled={isPending}
        >
          <Building2 className="h-4 w-4" />
          <span className="max-w-[160px] truncate">{displayLabel}</span>
          <ChevronsUpDown className="h-3.5 w-3.5 opacity-50" />
        </Button>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="start" className="w-64">
        <DropdownMenuLabel>Organizations</DropdownMenuLabel>
        <DropdownMenuSeparator />

        {/* All Organizations option */}
        <DropdownMenuItem
          onClick={() => handleSelect(null)}
          className="flex items-center justify-between"
        >
          <div className="flex items-center gap-2">
            <Building2 className="h-4 w-4 text-muted-foreground" />
            <span>All Organizations</span>
          </div>
          {!currentOrgId && <Check className="h-4 w-4" />}
        </DropdownMenuItem>

        <DropdownMenuSeparator />

        {/* Individual organizations */}
        {organizations.map((org) => (
          <DropdownMenuItem
            key={org.id}
            onClick={() => handleSelect(org.id)}
            className="flex items-center justify-between"
          >
            <div className="flex items-center gap-2">
              <Building2 className="h-4 w-4 text-muted-foreground" />
              <span className="truncate">{org.name}</span>
            </div>
            <div className="flex items-center gap-2">
              <Badge variant="secondary" className="text-xs">
                {org.ticket_count}
              </Badge>
              {currentOrgId === org.id && <Check className="h-4 w-4" />}
            </div>
          </DropdownMenuItem>
        ))}
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
