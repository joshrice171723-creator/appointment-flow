import React from 'react';
import { createRoot } from 'react-dom/client';
import { path } from './constants';
import Launch from './screens/Launch';
import Board from './screens/Board';
import Appointments from './screens/Appointments';
import Case from './screens/Case';
import Patient from './screens/Patient';
import PatientDetails from './screens/PatientDetails';
import Operations from './screens/Operations';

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
