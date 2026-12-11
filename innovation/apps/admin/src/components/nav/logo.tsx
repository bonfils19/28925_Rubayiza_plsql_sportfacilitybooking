import { Volleyball } from "lucide-react";
import { Link } from "react-router-dom";

export const Logo = () => {
  return (
    <Link
      to="/"
      className="flex items-center gap-3 select-none focus-visible:outline-none"
    >
      <span className="flex size-8 items-center justify-center bg-primary text-primary-foreground">
        <Volleyball className="size-5" strokeWidth={2} />
      </span>
      <span className="text-lg font-bold tracking-tight text-foreground leading-none">
        SSFMS ADMIN
      </span>
    </Link>
  );
};
