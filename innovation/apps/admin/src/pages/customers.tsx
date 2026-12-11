import { useQuery } from "@tanstack/react-query";
import type { CustomerSearchResult } from "@ssfms/shared";
import { useDeferredValue, useState } from "react";
import { Card } from "../components/card";
import { ErrorBox } from "../components/error-box";
import { SearchInput } from "../components/input";
import { PageIntro } from "../components/page-intro";
import { Table } from "../components/table";
import { api } from "../lib/api";

export default function CustomersPage() {
  const [search, setSearch] = useState("");
  const text = useDeferredValue(search.trim());

  const customers = useQuery({
    queryKey: ["customers", text],
    queryFn: () => api<CustomerSearchResult[]>(`/admin/customers?q=${encodeURIComponent(text)}`),
  });
  const rows = customers.data ?? [];

  return (
    <div className="flex flex-col gap-6">
      <PageIntro>
        Customers book with their customer ID. If someone has forgotten theirs, search for their name here and tell
        them the ID.
      </PageIntro>

      <Card
        title="Customers"
        description={customers.isSuccess ? `${rows.length} ${text ? "found" : "in total"}` : "Loading..."}
      >
        <div className="max-w-md">
          <SearchInput id="customer-search" aria-label="Search customers by name" value={search} onValueChange={setSearch} />
        </div>
        {customers.isError ? <ErrorBox error={customers.error} title="Customers could not be loaded" /> : null}
        <Table
          rows={rows}
          rowKey={(c) => c.customerId}
          empty={customers.isPending ? "Loading..." : "No customer has that name."}
          columns={[
            { header: "Customer ID", cell: (c) => <span className="font-medium text-primary">{c.customerId}</span> },
            { header: "Name", cell: (c) => c.customerName },
            { header: "Age", cell: (c) => c.ageGroup },
            { header: "Type", cell: (c) => c.customerType },
          ]}
        />
      </Card>
    </div>
  );
}
