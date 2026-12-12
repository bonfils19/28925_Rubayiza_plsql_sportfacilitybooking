import { Link } from "react-router-dom";

export const Logo = () => {
  return (
    <Link
      to="/"
      className="flex items-center gap-3 select-none focus-visible:outline-none"
    >
      <img src="/logo.png" alt="" className="size-10" />
      <span className="text-lg font-bold tracking-tight text-foreground leading-none">
        RBG SPORTS ADMIN
      </span>
    </Link>
  );
};
