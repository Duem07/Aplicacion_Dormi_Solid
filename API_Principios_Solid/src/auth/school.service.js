import axios from 'axios';

export class SchoolService {
    constructor() {
        this.apiUrl = 'https://ulv-api.apps.isdapps.uk/api/datos/';
    }

    async getStudentData(matricula) {
        try {
            const response = await axios.get(`${this.apiUrl}${matricula}`);
            return response.data?.Data?.student?.[0] || null;
        } catch (error) {
            return null;
        }
    }

    async getEmployeeData(clave) {
        try {
            const response = await axios.get(`${this.apiUrl}${clave}`);
            return response.data?.data?.employee?.[0] || null;
        } catch (error) {
            return null;
        }
    }
}
