import { withI18n } from '~/lib/i18n/with-i18n';
import {
  allowedModulesFromContext,
  getHomeContext,
  roleFromContext,
} from '~/lib/server/home-context';
import { requireUserInServerComponent } from '~/lib/server/require-user-in-server-component';

import { SidebarNav } from './_components/sidebar-nav';
import { HomeLayoutClient } from './_components/home-layout-client';

async function HomeLayout({ children }: React.PropsWithChildren) {
  // Ensure user is authenticated; redirects to sign-in if not. Cached per
  // request, so the page below reuses this instead of asking Auth again.
  const user = await requireUserInServerComponent();

  // Allowed modules and role come from one cached RPC (get_home_context),
  // shared with the page rendered below. If it fails we keep the old
  // fallback: every module visible, agent role.
  let allowedModules: string[] | null = null;
  let userRole: 'admin' | 'agent' | 'client' = 'agent';

  if (user?.sub) {
    const ctx = await getHomeContext();
    if (ctx) {
      allowedModules = allowedModulesFromContext(ctx);
      userRole = roleFromContext(ctx);
    }
  }

  return (
    <div className="flex h-screen bg-background">
      {/* Sidebar — icon rail (w-16) */}
      <SidebarNav
        allowedModules={allowedModules}
        isPlatformAdmin={userRole === 'admin'}
      />

      {/* Main Content + Topbar + AI Sidebar */}
      <HomeLayoutClient userRole={userRole}>{children}</HomeLayoutClient>
    </div>
  );
}

export default withI18n(HomeLayout);
