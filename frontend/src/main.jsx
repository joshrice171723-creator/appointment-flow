import React from 'react';
import { createRoot } from 'react-dom/client';
import { path } from './shared/constants';
import Launch from './features/workspaces/Launch';
import Board from './features/patient-flow/Board';
import Appointments from './features/appointments/Appointments';
import Case from './features/follow-up/Case';
import Patient from './features/patient-inbox/Patient';
import PatientDetails from './features/patient-details/PatientDetails';
import Operations from './features/operations/Operations';

const screens = {
  '/appointments': Appointments,
  '/front-desk': Board,
  '/patient': Patient,
  '/operations': Operations,
};
function screenForPath() {
  if (path.startsWith('/work/')) return Case;
  if (path.startsWith('/patient-details/')) return PatientDetails;
  return screens[path] || Launch;
}

const App = screenForPath();
createRoot(document.getElementById('root')).render(<App />);
