import { Navigate, Route, Routes } from "react-router-dom";
import Layout from "./components/layout";
import BookingsPage from "./pages/bookings";
import CheckInPage from "./pages/check-in";
import CustomersPage from "./pages/customers";
import DashboardPage from "./pages/dashboard";
import SecurityPage from "./pages/security";

function App() {
  return (
    <Routes>
      <Route element={<Layout />}>
        <Route index element={<DashboardPage />} />
        <Route path="bookings" element={<BookingsPage />} />
        <Route path="check-in" element={<CheckInPage />} />
        <Route path="customers" element={<CustomersPage />} />
        <Route path="security" element={<SecurityPage />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Route>
    </Routes>
  );
}

export default App;
